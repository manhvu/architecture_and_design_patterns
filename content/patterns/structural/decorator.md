# Decorator

## Intent

Attach additional responsibilities around a component while preserving the component contract, allowing independent wrappers to compose at runtime. Each decorator delegates to an inner component and contributes behavior before or after that delegation.

## Motivation

A cafe sells black coffee for $2, with milk and sugar as add-ons. Baking every combination into subclasses—milky coffee, sweet coffee, milky-sweet coffee—multiplies classes with each extra and forces the base design to anticipate combinations. `MilkDecorator` and `SugarDecorator` instead accept any `Coffee`, ask the inner drink for its description and cost, and add their own contribution. A black coffee with milk and sugar therefore costs the base $2 plus both add-ons, while plain coffee and every wrapper continue to satisfy the same client contract.

## Structure

**How to read this diagram:** the client depends on the component abstraction, never on a particular wrapper stack. The base component and all decorators implement that abstraction; each decorator also wraps one inner component, so composition determines behavior order.

```mermaid
flowchart LR
  Root["Composition root<br/>builds selected stack"] -->|supplies component| Client["CafeOrder<br/>client"]
  Client -->|description and cost| Coffee["Coffee<br/>component abstraction"]
  Black["BlackCoffee<br/>concrete component"] -->|implements| Coffee
  Milk["MilkDecorator<br/>wrapper component"] -->|implements| Coffee
  Sugar["SugarDecorator<br/>wrapper component"] -->|implements| Coffee
  Milk -->|delegates to inner| Coffee
  Sugar -->|delegates to inner| Coffee
```

- **Client (`CafeOrder`)** — uses `description` and `cost` without discovering how many wrappers are present.
- **Component (`Coffee`)** — is the shared abstraction preserved by the base and every wrapper.
- **Concrete component (`BlackCoffee`)** — supplies the base description and $2 cost.
- **Decorators (`MilkDecorator`, `SugarDecorator`)** — are wrapper components that delegate inward and add their own responsibility around the returned result.
- **Composition root** — names and orders the selected wrappers instead of letting unrelated modules mutate a hidden stack.

## Consequences

- **Benefit:** independent responsibilities combine at runtime without subclass combinations or edits to the base component.
- **Cost:** long chains obscure object identity and call order, and each delegation adds another place for latency and failures to arise.
- **Boundary:** transparent substitution holds only if decorators preserve the contract; wrapper order is part of the semantics when caching, authorization, retries, or metrics interact.

## Basic Recap

Decorator builds behavior as an ordered chain around a stable component interface. The inner object supplies core behavior, and each wrapper decides whether to invoke it, what to add, and how to handle the result. Composite uses a similar shared abstraction for many-child trees, whereas Decorator normally layers around one inner component. Proxy also preserves an interface, but its defining purpose is controlling access, initialization, or location rather than assembling optional feature combinations. When one fixed configuration suffices, a direct function or explicit pipeline is easier to inspect.

## Complex Scenario

An internal HTTP client starts with a minimal transport and is decorated with authentication, retries, caching, and metrics. Application services see only the standard client interface regardless of the stack selected for an endpoint. The team must decide whether retries sit outside authentication so refreshed headers are generated per attempt, and whether metrics measure each attempt or the whole logical request. Those semantics come from wrapper placement, not from the base transport.

**Scenario handoff:** `CafeOrder` corresponds to the application service (the client), `Coffee` to `HttpClient` (the component abstraction), `BlackCoffee` to `HttpTransport` (the concrete component), and `MilkDecorator` and `SugarDecorator` to `AuthDecorator`, `RetryDecorator`, `CacheDecorator`, and `MetricsDecorator`. The constraint changes from additive pricing to ordered side effects: a retry must re-enter authentication, and only a confirmed successful response should enter the cache.

### Worked retry, cache, and metrics trace

Start with `GET /data`, an empty cache, at most two attempts, and a transport that times out on attempt 1 before returning `200` on attempt 2. The stack is `Cache(MetricsRequest(Retry(MetricsAttempt(Auth(Transport)))))`, so authentication runs inside retry and request-level metrics surround the whole retry operation.

**How to read this diagram:** calls travel inward through named wrappers and results travel back outward. The alternative exhausts attempts and returns a failure without caching it; request-level metrics still observes the logical outcome.

```mermaid
sequenceDiagram
  autonumber
  participant C as Service<br/>client
  participant K as CacheDecorator<br/>outer wrapper
  participant R as RetryDecorator<br/>retry wrapper
  participant M as MetricsDecorator<br/>request scope
  participant A as AuthDecorator<br/>inner wrapper
  participant T as HttpTransport<br/>concrete component

  C->>K: send(GET /data)
  K->>M: cache miss then delegate
  M->>R: begin logical request
  R->>A: attempt 1
  A->>T: send with token t1
  T--xA: timeout
  A--xR: transient failure through attempt metrics
  alt Attempt 2 succeeds
    R->>A: attempt 2
    A->>T: send with refreshed token t2
    T-->>A: 200 response
    A-->>R: 200 through attempt metrics
    R-->>M: success after 2 attempts
    M-->>K: record logical success then return 200
    K-->>C: store success then return 200 with cache=miss
  else Attempt 2 also fails
    T--xA: timeout on final attempt
    R--xM: attempts exhausted
    M--xK: record logical failure
    K-->>C: explicit failure with no response cached
  end
```

1. `CacheDecorator` finds no entry and delegates instead of synthesizing a response. Request-scoped metrics starts one logical measurement around all retry work.
2. Attempt 1 passes through authentication with token `t1`; attempt-scoped metrics observes that call, and the transport timeout returns to retry as a transient failure.
3. Retry re-enters authentication, producing refreshed token `t2`, rather than reusing the first attempt's header. The `200` travels back through both metrics scopes, and the cache stores only this confirmed success. The service observes `200`, two attempts, and an initial cache miss.
4. If attempt 2 also fails, retry reports exhaustion, request metrics records the failed logical request, and the cache returns an explicit failure without turning it into a reusable cached response.

### Edge cases

- **Retries:** A retry decorator inside a cache may bypass caching on later attempts, while one outside it may repeat cache failures; the desired behavior needs an explicit sequence.
- **Concurrency:** Reusing one decorator with per-request mutable fields can mix headers and timing data, so request state belongs in invocation context.
- **Partial failure:** A response received before a metrics backend fails should not turn into a failed business request unless observability is deliberately made mandatory.
- **Composition visibility:** A composition root should name the full stack and document its order instead of letting each module add another invisible wrapper.

**Sketch** (illustrative pseudocode, not runnable):

```text
transport = HttpTransport()
attempts = MetricsDecorator(
    AuthDecorator(transport, tokenSource),
    scope = PER_ATTEMPT
)
logical = MetricsDecorator(
    RetryDecorator(attempts, retryPolicy),
    scope = PER_REQUEST
)
client = CacheDecorator(logical, cachePolicy)

response = client.send(request)
# Authentication is refreshed per attempt
# Request metrics surround retries
# Only cachePolicy-approved confirmed responses are stored
```

## When to Use / When Not to Use

Use when:

- Independent features layer onto a base in different combinations chosen by deployment or runtime wiring.
- You need to extend behavior without subclassing or editing the base, while preserving one component contract.
- The composition root can name wrapper order and tests can exercise interactions, not just isolated decorators.

Avoid when:

- Combinations are fixed and few; plain parameters, direct function composition, or an explicit pipeline is clearer.
- Add-on order silently changes security or consistency and callers can assemble arbitrary stacks; replace that freedom with a validated pipeline builder.
- The purpose is primarily lazy initialization, authorization, or controlling access to one subject; use Proxy. For a many-child whole-part structure, use Composite.

## Examples

Links to runnable code (same decorated-HTTP-client scenario, four languages):

- `examples/elixir/decorator/`
- `examples/dart/decorator/`
- `examples/go/decorator/`
- `examples/rust/decorator/`

Expected outcome: every implementation returns a base transport response through named wrapper behavior and reports metrics or composition-order semantics plus isolation of metrics degradation from business success. Dart demonstrates two attempts and a later cache hit; Go and Rust expose nested metrics/retry/authentication details, while Elixir prints per-attempt authentication and metrics-scope checkpoints. Output nesting and line counts vary.

Rendered output and source: [Example Gallery](../../examples/gallery.md#decorator).

## Anti-pattern / Failure Mode

- **Misuse:** stacking decorators until no one can identify the effective order or responsibility of the chain.
- **Review signal:** order-dependent wrappers are assembled anonymously in several places and tests cover only one wrapper at a time.

The dangerous version is **accidental policy created by wiring**. Moving cache outside authorization can share a private response, moving retry outside metrics changes what is counted, and swallowing a metrics failure can hide required audit loss. Decorators that add required methods also force downcasts and break transparent substitution. Review the complete stack as one unit: assert token refresh per attempt, cache eligibility, metric cardinality and failure policy, per-request state isolation, and the final error contract. Centralize construction and reject unsupported orders rather than documenting surprises after deployment.

## Related

- [Composite](composite.md) — Decorator layers around one inner component; Composite delegates through many-child trees.
- [Proxy](proxy.md) — Decorator composes additional duties; Proxy preserves the subject interface to control access, loading, or location.
- [Open/Closed](../../principles/solid.md#2-openclosed-principle-ocp) — wrappers extend behavior without modifying the concrete component.

## Exercise

1. Add a whipped-cream decorator costing $2. A black coffee with cream must print $4, and stacking cream twice must print $6, with no edits to existing add-ons. Explain where each $2 contribution enters the returned cost.
2. In the Dart HTTP example, force the first transport call to fail and verify that retry invokes the token source twice before success. Then make every attempt fail and verify that no failure is cached, logical metrics records one failed request, and a later call does not masquerade as a cache hit. Swap two wrappers and explain the observable semantic change.

## Self-check

- Why is a successful test of `AuthDecorator` alone insufficient for the full HTTP stack? <details><summary>Answer</summary>Its correctness depends on placement. Retry must re-enter it for fresh credentials, cache must not reuse unauthorized responses, and metrics scope determines whether attempts or the logical request are measured.</details>
- When would an explicit pipeline be preferable to freely composable decorators? <details><summary>Answer</summary>When the stack is fixed or only a few orders are safe. A validated pipeline makes order visible and prevents callers from creating security- or consistency-breaking combinations.</details>
- A metrics wrapper turns a successful transport response into a failure whenever its backend is unavailable. Is that always wrong? <details><summary>Answer</summary>No, but it is a deliberate reliability-policy choice. Make observability mandatory only when the domain requires it; otherwise preserve the business response and expose degraded telemetry separately.</details>
