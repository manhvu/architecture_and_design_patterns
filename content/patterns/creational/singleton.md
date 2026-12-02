# Singleton

## Intent

Ensure exactly one fully initialized coordinator owns a shared resource within a defined scope, and route callers to that same instance rather than allowing independent owners to diverge.

## Motivation

An application writes audit events to one rotating log file. If each module opens its own writer, entries can interleave, handles leak, and rotation occurs under competing lifecycle policies. A single `AuditCoordinator` opens the file once and serializes writes, but that mechanism works only when every caller receives the same fully initialized coordinator. Singleton centralizes that ownership and access, producing one ordering and cleanup policy; making the instance globally convenient is not the goal and should not replace explicit dependencies elsewhere.

## Structure

**How to read this diagram:** both callers use the `AuditWriter` abstraction, `SingletonAccess` is the controlled access point, and the concrete `AuditCoordinator` is the sole owner of the shared log resource.

```mermaid
flowchart LR
  CallerA["CallerA<br/>client"] -->|requests shared writer| Access["SingletonAccess<br/>getInstance"]
  CallerB["CallerB<br/>client"] -->|requests shared writer| Access
  Access -->|returns same instance| Sole["AuditCoordinator<br/>concrete singleton"]
  Sole -->|implements| Writer["AuditWriter<br/>client abstraction"]
  CallerA -->|append event| Writer
  CallerB -->|append event| Writer
  Sole -->|owns and serializes| Resource[("Shared audit log<br/>resource")]
```

- **Clients (`CallerA`, `CallerB`)** — perform writes through a common contract and must not create competing coordinators.
- **Client abstraction (`AuditWriter`)** — keeps business code focused on the operation it needs rather than singleton storage details.
- **Singleton access** — initializes at most once and publishes only a completely initialized instance.
- **Concrete singleton (`AuditCoordinator`)** — owns synchronization, resource lifecycle, cleanup, and bounded state.
- **Shared resource** — is the file, registry, device, or connection pool whose multiple owners would be incorrect.

Adaptation note: in Elixir prefer a named GenServer or application config over a Java-style static holder; the lesson is single ownership, not a keyword.

## Consequences

- **Benefit:** one coordinator controls initialization, serialization, cleanup, and resource policy, preventing per-caller instances from multiplying effects.
- **Benefit:** a controlled startup boundary can reject bad configuration before any caller observes a partially usable instance.
- **Cost:** global reach hides dependencies, couples tests through shared state, and makes lifetimes difficult to change or scope independently.
- **Boundary:** singleton construction does not make methods thread-safe or coordinate other processes; atomic operations and the meaning of “one” still require explicit design.

## Basic Recap

Singleton is a constraint about ownership and scope, not a general shortcut for obtaining dependencies. The stable requirement is that all callers coordinate through one resource owner; the risky part is how broadly that owner becomes reachable and how its state is reset or isolated. A composition root, supervised process, or dependency-injected single instance can enforce the same constraint with clearer lifetime and test boundaries. Factory Method chooses which product a workflow needs, whereas Singleton controls how many coordinating instances exist.

## Complex Scenario

An API gateway needs one process-wide token-bucket registry so all request handlers enforce the same per-client limits. Handlers may arrive on many worker threads, and creating a separate registry for each worker would multiply the allowed traffic. A singleton coordinator owns bucket creation, clock access, and cleanup, while the gateway's composition root installs it during startup. Tests receive an explicitly scoped registry instead of resetting hidden production state.

**Scenario handoff:** `AuditWriter` corresponds to the rate-limit access contract, `AuditCoordinator` to `RateLimitRegistry`, `SingletonAccess` to `initializeOnce`, and the audit log to shared token buckets. The callers become gateway handlers through their router. The runnable examples use this same registry scenario. The constraint that changes is concurrent, mutable accounting: writes must be serialized, but token consumption also needs atomic decisions, eviction, and an explicit process-versus-cluster scope.

### Worked initialization and limit trace

Start with a valid snapshot, fixed clock, bucket capacity policy, and client `acme`. Two initialization requests must return the same registry. Handler A consumes cost `3`, leaving seven units in a limit of ten; Handler B then requests cost `9` and is denied. The alternative rejects a corrupt snapshot before publishing any coordinator.

**How to read this diagram:** startup is the single-publication boundary, and the second initialization returns the existing registry rather than constructing another. The lower request interactions prove shared accounting, while the upper alternative shows fail-fast initialization.

```mermaid
sequenceDiagram
  autonumber
  participant Root as CompositionRoot
  participant Access as SingletonAccess
  participant Registry as RateLimitRegistry
  participant Router as GatewayRouter
  participant HandlerA as HandlerA
  participant HandlerB as HandlerB

  Root->>Access: initializeOnce(snapshot, fixed clock, eviction policy)
  alt Snapshot corrupt or clock initialization fails
    Access--xRoot: initialization error, no instance published
    Note over Root,Access: Gateway startup aborts before router construction
  else Initialization succeeds
    Access->>Registry: construct fully initialized coordinator
    Access-->>Root: registry R
    Root->>Access: initializeOnce(same configuration)
    Access-->>Root: same registry R
    Root->>Router: inject R
    HandlerA->>Router: request(client=acme, cost=3)
    Router->>Registry: take(acme, 3)
    Registry-->>Router: allow, used=3
    Router-->>HandlerA: allowed response
    HandlerB->>Router: request(client=acme, cost=9)
    Router->>Registry: take(acme, 9)
    Registry-->>Router: deny, retryAfter=windowRemaining
    Router-->>HandlerB: 429 response
  end
```

1. The composition root supplies clock, snapshot, and eviction configuration to the one initialization boundary.
2. If the snapshot or clock fails, initialization returns an error and no registry becomes reachable; gateway startup cannot continue with partial state.
3. On success, the registry is fully constructed before publication. A second initialization returns the same `R`, which the root injects into the router.
4. Handler A's cost-three request updates the shared `acme` bucket atomically to `used=3` and proceeds.
5. Handler B reaches that same bucket, not a worker-local copy. Cost nine would make twelve, so the registry denies it with retry metadata and the router returns `429`.
6. Bucket expiry and capacity remain the coordinator's responsibility. Another process would have its own `R`, so a distributed limit requires shared storage or cluster coordination instead of this process singleton alone.

### Edge cases

- **Concurrency:** lazy initialization must publish exactly one fully initialized coordinator; token updates also need atomicity, because single construction alone does not make the instance's methods thread-safe.
- **Memory pressure:** unlimited client keys grow buckets forever, so ownership includes expiry and capacity policy rather than merely shared access.
- **Partial failure:** if clock or persistent snapshot initialization fails, callers must not receive a partially usable singleton that later fails in unpredictable places.
- **Scope confusion:** a process singleton cannot enforce a tenant-wide limit across several gateway replicas; per-process, per-tenant, per-test, and per-cluster scopes are different requirements.

Define what “one” means: per process, per tenant, per test, or per cluster. A process singleton cannot by itself enforce a distributed rate limit.

**Sketch** (illustrative pseudocode, not runnable):

```text
Gateway.start(config):
    registry = RateLimitRegistry.initializeOnce(
        clock = config.clock,
        snapshot = loadSnapshotOrFail(config.snapshot),
        eviction = config.bucketEviction
    )
    # initializeOnce publishes only after every argument is valid
    router = Router(rateLimits = registry)
    return Gateway(router)

Router.handle(request):
    decision = rateLimits.take(request.clientKey, request.cost)
    if decision.allowed:
        return upstream(request)
    return tooManyRequests(decision.retryAfter)
```

## When to Use / When Not to Use

Use when:
- Independent coordinators would be incorrect, such as competing owners for one device handle, process-wide allocator, or serialized log writer.
- The scope and lifetime are explicit, initialization cannot expose partial state, and instance methods provide their own required synchronization.
- The coordinator has one focused resource responsibility, including cleanup and bounded-state policy.

Avoid when:
- Callers could receive one shared dependency directly from a composition root; constructor injection expresses the dependency and test lifetime more clearly.
- Tests need isolated state, lifetime differs per request or tenant, or a production `reset` hook would be needed to make behavior deterministic.
- The requirement spans multiple processes; use a shared transactional store or distributed coordinator instead of assuming a static instance is cluster-wide.

## Examples

Links to runnable code (same scenario, four languages):

- `examples/elixir/singleton/`
- `examples/dart/singleton/`
- `examples/go/singleton/`
- `examples/rust/singleton/`

Expected outcome: every implementation demonstrates that repeated initialization returns the same coordinator, uses that coordinator for shared writes or token decisions, reports bounded ownership or bucket eviction, and reports failed clock or snapshot initialization without publishing a partial instance. The observable operations differ: Elixir counts two writes, Go includes allowed and denied token requests plus serialized updates, Dart exercises capacity-two eviction, and Rust reports post-eviction state as a write-count surrogate. Output wording and line counts vary by language; identity, shared state, bounded ownership, and failed initialization are the contract.

Rendered output and source: [Example Gallery](../../examples/gallery.md#singleton).

## Anti-pattern / Failure Mode

- **Misuse:** turning a singleton into a global service locator for configuration, repositories, loggers, and unrelated business services.
- **Review signal:** constructors are replaced by static lookups and tests become order-dependent or require global resets.

Even a genuinely single instance can be operationally unsafe if uniqueness is mistaken for synchronization. Mutable buckets still need atomic updates, bounded memory, and a defined cleanup lifecycle, and lazy publication must not expose fields before initialization completes. Review contention tests, failed-startup behavior, eviction under high-cardinality keys, and interactions across process replicas. If a container already owns the lifecycle, prefer registering and injecting one scoped instance; a global reset helper in production is evidence that ownership and test boundaries are inverted.

## Related

- [Factory Method](factory-method.md) — controls which product a workflow receives rather than enforcing one shared coordinator.
- [Test Isolation](../../principles/testing.md#74-test-isolation-principle) — explains why hidden shared state makes tests order-dependent and favors explicit scoped dependencies.
- [Dependency Inversion](../../principles/solid.md#5-dependency-inversion-principle-dip) — keeps callers dependent on an abstraction rather than the concrete shared instance.

## Exercise

1. Add a test-scoped `reset` operation that clears registry state without exposing it in production request code. Run two tests in both orders and in parallel, then explain why injecting a fresh scoped registry is safer than relying on reset.
2. In one runnable example, simulate a corrupt snapshot during first initialization and concurrent valid initialization attempts afterward. Verify that no partial instance is visible, exactly one ready coordinator is published, token updates remain atomic, and capacity eviction cannot exceed its bound.

## Self-check

- Two callers receive the same object, yet the rate limit is exceeded under concurrency. Why does identity not prove correctness? <details><summary>Answer</summary>Singleton guarantees shared ownership, not atomic method behavior. Check-then-update token operations can still race unless the coordinator serializes or transactionally updates its state.</details>
- A gateway scales from one process to three. Why can its per-client allowance triple? <details><summary>Answer</summary>Each process owns a separate singleton and bucket map. Enforcing one cluster-wide budget requires shared state or distributed coordination with an explicitly defined consistency policy.</details>
- Why prefer an injected container-managed single instance over static access in request code? <details><summary>Answer</summary>It preserves the same one-instance constraint while making the dependency visible and allowing tests or other scopes to supply independent lifetimes without global resets.</details>
