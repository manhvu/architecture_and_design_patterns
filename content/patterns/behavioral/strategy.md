# Strategy

## Intent

Package each variant of one step behind a common contract so a context can delegate that step without knowing which variant it received. The caller or composition root chooses the variant; the context keeps the surrounding workflow stable.

## Motivation

A shop checkout calculates an order total the same way every time, but paying that total differs: card talks to a gateway, cash opens a drawer, and wallet calls a phone API. If `Order.checkout` branches on every payment type, adding wallet means editing and retesting the whole checkout flow, including unrelated card and cash paths.

Strategy separates the three decisions that this branching mixes together:

1. **Selection:** checkout wiring chooses a `PayMethod` from the requested payment type.
2. **Orchestration:** `Order` validates and totals the order, then delegates payment at one named boundary.
3. **Variation:** `CardPay`, `CashPay`, or `WalletPay` performs only its own payment mechanism and returns the same result shape.

Consequently, a new payment method adds a new implementation and registration entry instead of another branch inside `Order`.

## Structure

**How to read this diagram:** the composition root selects a strategy, the context depends only on the strategy contract, and each concrete strategy fulfills that contract with a different mechanism.

```mermaid
flowchart LR
  Root["Composition root<br/>selects payment method"] -->|injects selected variant| Order["Order<br/>context"]
  Order -->|pay total through contract| PayMethod["PayMethod<br/>strategy contract"]
  CardPay["CardPay<br/>gateway charge"] -->|implements| PayMethod
  CashPay["CashPay<br/>open drawer"] -->|implements| PayMethod
  WalletPay["WalletPay<br/>phone API charge"] -->|implements| PayMethod
```

- **Composition root** — maps configuration or a request attribute to a valid variant; this is where selection logic lives.
- **Context (`Order`)** — owns validation, totaling, and the payment step's place in the workflow; it does not inspect the concrete payment type.
- **Strategy (`PayMethod`)** — defines compatible inputs, outputs, and failure semantics for every variant.
- **Concrete strategies** — implement the same payment contract while hiding gateway, drawer, or phone-API details.

## Consequences

- **Benefit:** new variants plug in without editing the context's flow, and each variant can be tested with contract-compatible inputs and failures.
- **Benefit:** selection, orchestration, and algorithm behavior can change independently when their boundaries are kept explicit.
- **Cost:** more small units and wiring to discover; for one stable two-line branch, that indirection can cost more than it saves.
- **Constraint:** the context must not weaken the shared contract with concrete-type checks, and the composition root still needs validated, safe selection rules.

## Basic Recap

Use Strategy when the **workflow shape stays stable** but one algorithm inside it varies. The context owns when the step runs, the selected strategy owns how it runs, and the composition root owns why that variant was chosen. If behavior instead changes because an object's own lifecycle state changed, State is the closer model; if subclasses fill steps in a fixed inheritance hierarchy, Template Method is the closer model.

## Complex Scenario

A distributed API gateway enforces request limits using fixed-window, sliding-window, and token-bucket strategies behind a `LimitAlgorithm` interface. Administrators select an algorithm per route without modifying request handling. Unlike the checkout example, the varying step now includes shared-state and concurrency semantics, so the strategy contract must cover atomic consumption and retry metadata as well as an allow-or-throttle answer.

**Scenario handoff:** `Order` corresponds to `RateLimiter` (the stable context), `PayMethod` to `LimitAlgorithm` (the varying contract), and the checkout composition root to `PolicyRegistry` (the selection owner). `CardPay` and its peers correspond to `FixedWindow` and its peers. The constraint that changes is state: checkout variants complete a payment, while limiter variants must atomically account for shared budget.

### Worked request and failure trace

Start with request `POST /search`, client `acme`, cost `2`, and a fixed-window policy with limit `5`, fail-open degradation, and `4` units already consumed in the current window.

**How to read this diagram:** solid requests travel from the gateway through selection and atomic budget consumption; the lower alternatives show the two outcomes that prevent the request from following the normal forward path.

```mermaid
sequenceDiagram
  autonumber
  participant G as Gateway
  participant R as RateLimiter<br/>context
  participant P as PolicyRegistry<br/>selection owner
  participant A as FixedWindow<br/>strategy
  participant S as StateStore
  participant U as Upstream

  G->>R: check(route=/search, client=acme, cost=2)
  R->>P: policyFor(/search)
  P-->>R: FixedWindow, limit=5, failOpen
  R->>A: consume(key=acme:/search, cost=2)
  alt State store unavailable
    A--xR: StateStoreUnavailable
    R-->>G: allow + degraded=true (route fail-open policy)
  else State store available
    A->>S: consumeAtomically(key, cost, now)
    S-->>A: committed count=6
    alt Committed count exceeds limit
      A-->>R: throttle, retryAfter=windowRemaining
      R-->>G: Decision(throttle, retryAfter, fixed-window)
    else Committed count within limit
      A-->>R: allow, retryAfter=0
      R-->>G: Decision(allow, 0, fixed-window)
      G->>U: forward request
      U-->>G: upstream response
    end
  end
```

The starting request throttles because `4 + 2 = 6` exceeds the limit of `5`; no upstream call occurs. If the same policy instead starts with `2` consumed, the committed count becomes `4`, the strategy returns `allow`, and the gateway forwards once. If the store is unavailable, the context does not invent an algorithm result: it applies the route's explicit fail-open or fail-closed policy and marks the result degraded.

### Edge cases

- **Concurrency:** simultaneous requests can all pass if read-modify-write updates are not atomic, even when each strategy passes a single-threaded test. The store operation must reserve budget atomically.
- **Retries:** a client retry is another request and normally consumes budget; an internal gateway retry needs an explicit rule about whether it re-enters the strategy.
- **Partial failure:** an unavailable store triggers route-specific fail-open or fail-closed behavior and observable degraded enforcement, never a silent default.
- **Memory pressure:** high-cardinality client keys require expiry and bounded local caches regardless of the selected algorithm.
- **Configuration:** an unknown algorithm name must be rejected or mapped to a documented safe default at the selection boundary, not resolved through arbitrary runtime code loading.

**Sketch** (illustrative pseudocode, not runnable):

```text
RateLimiter.check(request):
    policy = policies.forRoute(request.route)       # validated selection
    key = policy.clientKey(request)
    try:
        result = policy.algorithm.consumeAtomically(
            key, request.cost, clock.now
        )
        return Decision(result.allowed, result.retryAfter, policy.name)
    except StateStoreUnavailable:
        return degradedDecisionFor(request.route, policy.name)

Gateway.handle(request):
    decision = limiter.check(request)
    if decision.allowed:
        return forward(request)
    return throttle(decision.retryAfter, decision.degraded)
```

## When to Use / When Not to Use

Use when:
- Multiple variants of the **same step** swap per request, route, deployment, or test, and their inputs, outputs, and failure semantics can share one contract.
- Each variant needs independent testing or evolution while the surrounding orchestration remains stable.
- Selection can live in one composition root, registry, or policy boundary rather than leaking throughout the workflow.

Avoid when:
- Only one stable variant exists; keep the direct call or small conditional until real variation appears.
- Variants require different workflow shapes or incompatible side-effect guarantees; model separate workflows or explicit ports instead of forcing a common strategy.
- Behavior should follow an object's internal lifecycle; use State rather than letting a caller repeatedly inject the next state-specific algorithm.

## Examples

Links to runnable code (same rate-limit scenario, four languages):

- `examples/elixir/strategy/`
- `examples/dart/strategy/`
- `examples/go/strategy/`
- `examples/rust/strategy/`

Expected outcome: each language-specific trace demonstrates algorithm selection, allow/throttle decisions, retry-budget treatment, an explicit degraded-store policy, and bounded-state guidance. Output wording and line counts vary by language; the documented behavioral checkpoints are the contract.

Rendered output and source: [Example Gallery](../../examples/gallery.md#strategy).

## Anti-pattern / Failure Mode

- **Misuse:** a strategy interface has one implementation and no expected variants, adding indirection without a decision to isolate.
- **Review signal:** callers still switch on concrete type tags, or every new variant requires editing the context.

The deeper failure is **contract drift**. Strategies return incompatible result shapes or hide different atomicity, retry, and side-effect assumptions, so the context grows concrete-type checks to compensate. Dynamic algorithm names accepted without validation create a related risk: configuration becomes an unsafe runtime dependency lookup. Review contract tests across every variant, contention tests for shared-state algorithms, and the registry's rejection path for unknown names.

## Related

- [State](state.md) — Strategy selects a peer algorithm from outside; State changes behavior as the object's own lifecycle evolves.
- [Template Method](template-method.md) — Strategy injects a varying step through composition; Template Method supplies it through subclass hooks.
- [Order Pipeline](../../practice/order-pipeline.md) — applies Strategy to payment variants while keeping retry and idempotency semantics explicit.

## Exercise

1. Add a sliding-window strategy to one runnable example without changing `Gateway.handle`. Register it for one route, prove that an over-budget request throttles with retry metadata, and prove that an unavailable store follows the route's configured degradation policy.
2. For the introductory checkout analogy, add a wallet method that charges a $1 fee. The wallet total should print `$101` while the other methods print `$100`, with no payment-type branch added to `Order`.

## Self-check

- A new algorithm needs a different result type and retry semantics. Should you add it as another Strategy? <details><summary>Answer</summary>Not until the contract can represent those semantics uniformly. Otherwise the context will grow variant-specific checks, so redesign the boundary or use separate workflows.</details>
- Why should the composition root, rather than each strategy, own route-based selection? <details><summary>Answer</summary>Central selection keeps route knowledge out of algorithms, gives unknown names one validation path, and lets every strategy remain focused on its computation.</details>
- A deployment moves automatically through pending, running, and failed behavior. Why is State a better fit? <details><summary>Answer</summary>The object's own lifecycle transition determines the next behavior; an external caller is not simply choosing a peer algorithm for one stable step.</details>
