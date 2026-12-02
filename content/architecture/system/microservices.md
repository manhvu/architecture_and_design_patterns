# Microservices

## Intent

Decompose the system into small services that each own one capability and its data, and that build, deploy, and scale independently.

## When It Helps

- Multiple autonomous teams need to ship without blocking each other.
- Different parts of the system have very different scaling or availability needs.
- The domain has stable, well-understood bounded contexts worth isolating.

## Structure

**How to read this topology:** each service is a separate deployable and the only writer to its database. Solid request arrows cross versioned network contracts with a shared deadline; event arrows carry facts for later reactions. Neither path grants table access or requires lockstep deployment.

```mermaid
flowchart LR
  Clients["Clients"] -->|authenticated request| GW["API gateway<br/>independent deployable"]
  GW -->|versioned sync API| Orders["Orders service"]
  GW -->|versioned sync API| Catalog["Catalog service"]
  GW -->|versioned sync API| Billing["Billing service"]
  Orders -->|exclusive orders writes| OrdersDB[("Orders DB")]
  Catalog -->|exclusive catalog writes| CatalogDB[("Catalog DB")]
  Billing -->|exclusive billing writes| BillingDB[("Billing DB")]
  Orders -->|billing command<br/>same operation key| Billing
  Billing -->|published billing fact| Events[("Billing events")]
  Events -->|independent subscription| Analytics["Analytics worker"]
  Analytics -->|exclusive analytical writes| AnalyticsDB[("Analytics store")]
```

- **Deployment unit:** each service has its own artifact, pipeline, runtime, scaling policy, and rollback.
- **Communication:** synchronous HTTP or gRPC calls serve immediate decisions; asynchronous events carry subsequent facts. Both require explicit timeout, compatibility, and retry semantics.
- **Data ownership:** services exclusively write their stores and expose data through APIs or events. The gateway and broker own no service business records.

## Rules

1. Each service owns its data exclusively; access from outside happens only through its API or published events.
2. Services deploy independently — a deploy of one must never require a lockstep deploy of another.
3. Prefer backward-compatible API evolution over coordinated breaking changes.
4. Each service carries its own health checks, dashboards, and runbooks; there is no single shared runtime to hide behind.

## Illustrative Snippet

> Illustrative pseudocode — not runnable.

```text
# sketch: per-service deploy + owned data
service orders:
  deploy: orders:v42 (3 replicas, scales on queue depth)
  db: orders_db (owned, no external access)
  publishes: order.placed

service billing:
  deploy: billing:v17 (2 replicas, scales on CPU)
  db: billing_db (owned)
  subscribes: order.placed -> charge()

# forbidden: billing querying orders_db directly
```

## Basic Recap

Independent deployment and data ownership move coordination from a shared codebase into versioned contracts, recovery protocols, and team operations. A hot capability can gain capacity without a fleet-wide release, but every cross-service decision now needs a deadline, partial-failure semantics, and an owner for reconciliation. Small repositories alone provide none of those guarantees.

## Complex Scenario

An online shop runs catalog, cart, inventory, orders, and payment as separate services. During a tenfold flash-sale burst, client checkout `O-77` requests one unit of `SKU-9` with payment key `pay-77` and a 2500 ms end-to-end deadline. Inventory saturates while recommendations remain noncritical. The payment provider later times out after possibly accepting the charge, so checkout must distinguish an unknown effect from a safe failure.

### Topology and ownership

**How to read this topology:** the gateway authenticates and forwards one deadline rather than owning a second retry policy. Orders calls inventory and payment through contracts; only inventory writes stock and only payment writes its ledger. The external processor is not a source of ledger truth until payment records the recovered result, and recommendations consume events outside the checkout deadline.

```mermaid
flowchart LR
  Clients["Web and mobile clients"] -->|checkout + deadline| Gateway["API gateway<br/>auth and request admission"]
  Gateway --> Cart["Cart service"]
  Gateway --> Orders["Orders service"]
  Gateway --> Catalog["Catalog service"]
  Orders -->|reservation API<br/>one retry owner| Inventory["Inventory service"]
  Orders -->|payment API<br/>stable operation key| Payment["Payment service"]
  Cart -->|exclusive cart writes| CartDB[("Cart DB")]
  Catalog -->|exclusive catalog writes| CatalogDB[("Catalog DB")]
  Inventory -->|conditional stock writes| StockDB[("Stock DB")]
  Orders -->|exclusive order writes| OrderDB[("Order DB")]
  Payment -->|exclusive ledger writes| Ledger[("Payment ledger")]
  Payment -->|authorize or query by pay-77| Processor["External payment processor"]
  Orders -->|order facts after commit| Events[("Order events")]
  Events -->|noncritical subscription| Recommendations["Recommendation worker"]
  Recommendations -->|owned recommendation writes| RecommendationDB[("Recommendation store")]
```

### Timed retry and ambiguous-payment walkthrough

**How to read this sequence:** labels `1` through `8` match the narrative. Orders alone retries inventory within the shared budget, preventing gateway retries from multiplying each attempt. The payment timeout is unresolved until status is queried with the original operation key.

```mermaid
sequenceDiagram
  participant C as Client
  participant G as API Gateway
  participant O as Orders Service
  participant I as Inventory Service
  participant S as Stock DB
  participant P as Payment Service
  participant L as Payment Ledger
  participant X as Payment Processor
  participant D as Order DB

  C->>G: 1. Checkout O-77 SKU-9 pay-77 deadline 2500 ms
  G->>O: Forward same deadline without gateway retry
  O->>I: 2. Reserve one SKU-9 with 600 ms attempt timeout
  I--xO: Timeout during tenfold inventory saturation
  Note over G,O: Three attempts at each layer would cause nine calls
  Note over I: Scale on pending reservations and p95 latency
  alt Retry budget remains and retry succeeds
    O->>I: 3. One jittered retry owned by Orders only
    I->>S: Conditional write stock greater than zero
    S-->>I: Reservation R-77 committed
    I-->>O: Reserved until deadline
    O->>P: 4. Authorize 49.00 with operation key pay-77
    P->>L: 5. Load or create payment intent pay-77
    P->>X: Authorize 49.00 with key pay-77
    X--xP: Timeout after possible capture
    P->>L: 6. Record UNKNOWN with request fingerprint
    P-->>O: 202 Payment pending
    O->>P: 7. Query payment status using pay-77
    P->>X: Query authorization by key pay-77
    alt Processor confirms capture
      X-->>P: Captured pay-77
      P->>L: 8. Commit CAPTURED once
      P-->>O: Captured
      O->>D: Mark O-77 paid
      O-->>G: 200 Paid
      G-->>C: 200 Paid
    else Status remains unknown
      X-->>P: Unknown
      P-->>O: 202 Pending
      O-->>G: 202 Pending with recovery key pay-77
      G-->>C: 202 Recovery pending
    end
  else Retry budget exhausted
    O-->>G: 503 Reservation unavailable
    G-->>C: 503 No payment attempted
  end
```

1. **Propagate one attempt context.** The gateway forwards `O-77`, `pay-77`, the trace ID, and the original 2500 ms deadline. It does not schedule its own retries on top of downstream policies.
2. **Fail before multiplying load.** Inventory's first reservation attempt exceeds its 600 ms budget. Inventory scales on pending reservations and latency, but autoscaling lag is not a reason for every caller to retry immediately.
3. **Spend one explicit retry budget.** Only Orders retries, after jitter and only if deadline remains. Three gateway attempts times three Orders attempts would produce nine inventory calls; the corrected policy permits one additional call. If the budget is exhausted, checkout returns `503` and never starts payment.
4. **Use a stable business-operation key.** After reservation `R-77` commits, Orders requests exactly one logical authorization for `pay-77`. A new HTTP attempt must not create a new payment identity.
5. **Create recoverable evidence.** Payment loads or creates an intent with the amount and request fingerprint. Reusing `pay-77` with a different amount is rejected rather than overwriting the original operation.
6. **Represent ambiguity honestly.** The processor timeout may follow a real capture. Payment records `UNKNOWN` and returns `202 Pending`; it must not report failure and blindly authorize again.
7. **Recover by query, not repeated effect.** Orders asks payment for status using `pay-77`, and payment queries the processor with that same key. No second authorization is issued.
8. **Commit only the recovered result.** If the processor confirms capture, the ledger transitions once to `CAPTURED` and Orders marks `O-77` paid before returning `200`. If status remains unknown, both return `202` and leave recovery pending with the reservation expiry and reconciliation runbook active.

**Worked outcome:** the flash sale adds inventory capacity without ninefold retry amplification, and checkout never claims success before stock and payment evidence exist. The confirmed branch records one capture for `pay-77`; the unresolved branch remains visibly pending instead of risking a duplicate charge. A noncritical recommendation delay does not consume the checkout deadline. Independent service scaling helps, but the end-to-end budget, saga, and reconciliation protocol make the result safe.

**Edge cases:** concurrent purchases need conditional stock writes, and an abandoned reservation must expire or be compensated without releasing another order's stock. If a later saga step fails after capture, record a compensating refund rather than deleting the payment. Provider status can also be delayed, so recovery needs bounded polling plus reconciliation. Event order is guaranteed only per documented key, and a timeout after `CAPTURED` still requires idempotent order updates.

**Sketch** (illustrative pseudocode, not runnable):

```text
request checkout:
  trace_id: propagated
  total_deadline: 2500ms
  checkout_id: O-77
  payment_operation_key: pay-77

call gateway -> orders:
  retry: none
  forward: remaining_deadline

call orders -> inventory:
  timeout: min(600ms, remaining_deadline)
  retry_owner: orders_only
  retries: 1_if_budget_allows
  backoff: full_jitter
  circuit_breaker: open_after_50_percent_timeouts

service inventory:
  autoscale_on: [reservation_p95, pending_reservations]
  reservation: conditional_write(stock > requested)

service payment:
  on_authorize:
    intent = ledger.load_or_create(pay-77, request_fingerprint)
    reject_if_fingerprint_differs(intent)
    result = processor.authorize_once(pay-77, amount)
    on_timeout:
      ledger.record(UNKNOWN)
      return pending(pay-77)
  recovery:
    query_processor_by_operation_key(pay-77)
    ledger.transition_once(UNKNOWN -> CAPTURED) only_when_confirmed

saga:
  payment_unknown -> query_by_operation_key_then_reconcile
  reservation_abandoned -> expire_after_2m
  captured_but_checkout_failed -> compensating_refund
```

## Trade-offs

- Benefit: independent scaling and deployment — hot services scale alone and teams release on their own cadence.
- Benefit: fault and technology isolation — one service can fail or adopt a new stack without forcing the whole system along.
- Cost: distributed operations — service discovery, versioning, retries, tracing, and many pipelines multiply operational load.
- Cost: data consistency gets harder — cross-service transactions become sagas or eventual consistency instead of one database commit.

## When to Use / When Not to Use

Use when:
- A capability's measured scaling, availability, compliance, or rollback requirement justifies a separate data store and on-call owner, and its bounded context can be tested without another service's internals.
- The organization can fund consumer-driven contract tests, distributed tracing, migration compatibility, retry governance, and reconciliation as permanent product work rather than later platform enhancements.

Avoid when:
- The same result is achievable with a modular monolith and one transactional database, especially when boundaries still change weekly or one team carries operations.
- A user operation requires a deep synchronous chain to meet a tight latency or atomicity budget; colocate that decision and distribute only subsequent work.
- Services would share release trains, credentials, schemas, or a single unowned recovery process. Those constraints negate independence while retaining network cost.

## Anti-pattern / Failure Mode

- **Misuse:** splitting deployables while retaining shared tables, distributed transactions, and lockstep releases.
- **Review signal:** one user request traverses many services with independent retries and no single deadline or recovery owner.

## Failure Modes / Trade-offs

- **Distributed monolith:** shared schemas and release trains prevent independent failure and rollback even with separate containers. Enforce private data and consumer-tested contracts before adding more services.
- **Chatty boundaries:** entity-sized services turn one screen into a network orchestration problem. Measure whole business operations and dependency latency before drawing boundaries.
- **Retry amplification:** nested policies multiply requests and accelerate saturation. Assign one retry owner per operation, propagate the original deadline and operation key, and alert on retry rate as well as total traffic.
- **Ambiguous side effects:** a timeout is not proof that payment or another external effect failed. Persist an operation record, query status by its stable key, and reconcile unresolved states instead of issuing a fresh effect.
- **Saga gaps:** reserving stock, charging, and updating an order are separate commits. Explicit compensation, expiry, and idempotent transitions are required; distributed rollback cannot be assumed.
- **Operational displacement:** focused scaling and autonomous releases save coordination only if tracing, schema evolution, data reconciliation, security patching, and 24/7 ownership have funded homes.

### Constraint-based use / avoid

| Constraint | Recommendation |
|---|---|
| Multiple autonomous teams with stable bounded contexts | **Use** services where ownership and release independence solve measured coordination problems. |
| Very different scaling or availability targets per capability | **Use** independently scalable services with explicit dependency budgets. |
| Team lacks mature observability and on-call capacity | **Avoid** broad decomposition; a modular monolith has a smaller operational burden. |
| Strict end-to-end latency below a few milliseconds | **Avoid** deep service chains; colocate critical decisions and use events for secondary work. |
| Compliance scope differs sharply between payment and content | **Use** separate deployables only if credentials, networks, and audit ownership are separated too. |

## Related Patterns

- [Modular Monolith](modular-monolith.md) — prefer it first when boundaries are uncertain; it is cheaper to run than services.
- [Event-Driven](event-driven.md) — the common way microservices stay decoupled, reacting to events instead of chaining calls.
- [SOA](soa.md) — an earlier, coarser-grained take on reusable services, often with a central bus instead of independent services.
- [You Build It, You Run It](../../principles/development.md#91-you-build-it-you-run-it) — ownership per service.
- [Event-Driven Payments](../../practice/event-driven-payments.md) — duplicate-safe processing across services.