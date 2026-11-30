# Singleton — Depth

> Main page: [singleton](../singleton.md).

## Basic Recap

Singleton guarantees that one instance of a type exists within a defined scope
and provides a common access point to it. It centralizes lifecycle and
coordination for a resource whose independent copies would be incorrect. Its
value comes from single ownership, not from making every dependency globally
reachable. In practice, dependency injection, a process registry, or application
composition can express the same constraint more explicitly.

## Complex Scenario

An API gateway needs one process-wide token-bucket registry so all request
handlers enforce the same per-client limits. Handlers may arrive on many worker
threads, and creating a separate registry for each worker would multiply the
allowed traffic. A singleton coordinator owns bucket creation, clock access, and
cleanup, while the gateway's composition root installs it during startup. Tests
receive an explicitly scoped registry instead of resetting hidden production
state.

**Edge cases**

- **Concurrency:** Lazy initialization must publish exactly one fully initialized
  coordinator; token updates also need atomicity, because single construction
  alone does not make the instance's methods thread-safe.
- **Memory pressure:** Unlimited client keys grow buckets forever, so ownership
  includes expiry and capacity policy rather than merely shared access.
- **Partial failure:** If clock or persistent snapshot initialization fails,
  callers must not receive a partially usable singleton that later fails in
  unpredictable places.

Define what "one" means: per process, per tenant, per test, or per cluster. A
process singleton cannot by itself enforce a distributed rate limit.

**Sketch** (illustrative pseudocode, not runnable):

```text
Gateway.start(config):
    registry = RateLimitRegistry.initializeOnce(
        clock = config.clock,
        snapshot = loadSnapshotOrFail(config.snapshot),
        eviction = config.bucketEviction
    )
    router = Router(rateLimits = registry)
    return Gateway(router)

Router.handle(request):
    decision = rateLimits.take(request.clientKey, request.cost)
    if decision.allowed:
        return upstream(request)
    return tooManyRequests(decision.retryAfter)
```

## Anti-Pattern / Failure Modes

- **Misuse symptom:** Singleton becomes a service locator for configuration,
  repositories, loggers, and business services simply to avoid passing
  arguments. Tests then depend on execution order, and request code conceals its
  real collaborators behind static access.
- **Review signal:** Watch for global `reset` helpers in production paths,
  constructors replaced by static lookups, and mutable singleton fields without
  synchronization or eviction. A class called a singleton whose lifecycle is
  actually managed by a container should usually be injected as a normal scoped
  dependency instead.