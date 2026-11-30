# Strategy — Depth

> Main page: [strategy](../strategy.md).

## Basic Recap

Strategy encapsulates interchangeable algorithms behind one contract and lets a
context delegate the varying step. Selection occurs through configuration,
request attributes, or composition rather than a growing conditional inside the
workflow. Each strategy should honor compatible inputs, outputs, and failure
semantics. The pattern separates algorithm choice from orchestration, but it
does not decide which choice is safe for a given situation.

## Complex Scenario

A distributed API gateway enforces request limits using fixed-window,
sliding-window, and token-bucket strategies behind a `LimitAlgorithm` interface.
The limiter context loads a client's current state, delegates the decision, and
returns a common allow-or-throttle result with retry metadata. Administrators
select an algorithm per route without modifying request handling. Shared state
storage and concurrency requirements are part of the strategy contract, not an
afterthought hidden in each implementation.

**Edge cases**

- **Concurrency:** Simultaneous requests can all pass if read-modify-write state
  updates are not atomic, even though each strategy works in a single-threaded
  test.
- **Retries:** A client retry is another request and normally consumes budget;
  internal gateway retries need a clear rule about whether they re-enter the
  strategy.
- **Partial failure:** If the shared state store is unavailable, the context must
  apply a route-specific fail-open or fail-closed policy and report degraded
  enforcement.
- **Memory pressure:** High-cardinality client keys require expiry and bounded
  local caches regardless of the chosen algorithm.

Strategies may return different diagnostic details, but the context must
normalize them without weakening the common decision contract.

**Sketch** (illustrative pseudocode, not runnable):

```text
RateLimiter.check(request):
    policy = policies.forRoute(request.route)
    key = policy.clientKey(request)
    result = policy.algorithm.consumeAtomically(key, request.cost, clock.now)
    return Decision(result.allowed, result.retryAfter, policy.name)

Gateway.handle(request):
    try:
        decision = limiter.check(request)
    except StateStoreUnavailable:
        decision = degradedDecisionFor(request.route)
    return forward(request) if decision.allowed else throttle(decision)
```

## Anti-Pattern / Failure Modes

- **Misuse symptom:** Strategies have subtly incompatible contracts, and the
  context grows type checks to compensate for different result shapes or state
  requirements. Introducing separate strategy classes for trivial one-line
  branches can also obscure behavior without enabling real interchange.
- **Review signal:** Look for selection strings scattered through request code,
  algorithms with different retry or atomicity assumptions, and tests that never
  exercise strategies under contention. A configurable strategy name accepted
  without validation can turn a small extension point into an unsafe runtime
  dependency lookup.