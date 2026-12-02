# Hexagonal Architecture

## Intent

Isolate core business logic in the center and reach everything outside it — UI, databases, external APIs — only through explicit ports with adapters on each side.

## When It Helps

- Business rules matter more than any single framework, database, or delivery mechanism.
- You need to swap infrastructure, such as changing database vendor or adding a CLI beside the web UI, without rewriting logic.
- Tests should drive the core through ports using fake adapters instead of booting real infrastructure.

## Structure

**How to read this port-and-adapter view:** inbound requests travel from a driving adapter through a core-owned driving port. The core calls only driven ports that it defines, while driven adapters point inward to implement those contracts. An adapter-to-port arrow means source-code implementation, not an upward business callback.

```mermaid
flowchart LR
  subgraph Outside["Outside the application"]
    UI["Web UI or CLI"]
    PA["Driving adapters<br/>controllers and command translators"]
    DA["Driven adapters<br/>SQL repository and HTTP client"]
    DB[("Database")]
    API["External provider"]
  end
  subgraph Hexagon["Application and core"]
    PI[["Driving port<br/>use-case contract"]]
    CORE(["Core logic<br/>business policy"])
    PO[["Driven port<br/>core-owned storage or provider contract"]]
  end
  UI -->|transport request| PA
  PA -->|calls inward contract| PI
  PI -->|invokes use case| CORE
  CORE -->|depends only on abstraction| PO
  DA -->|implements inner contract| PO
  DA -->|owns persistence protocol| DB
  DA -->|owns provider protocol| API
```

- **Deployment unit:** adapters and the core can remain in one deployable. The boundary controls imports and replaceability, not the number of processes.
- **Communication:** driving adapters translate HTTP, CLI, or job input into port commands. Driven adapters translate core requests into SQL, messaging, or provider protocols and translate failures back into domain outcomes.
- **Data ownership:** the core owns the meaning of commands, results, and port contracts. Each adapter owns its external representation and connection lifecycle; the database or provider does not define core policy.

## Rules

1. Core logic depends only on port interfaces it defines; it never imports an adapter, framework, or driver directly.
2. All inbound calls from UI, CLI, tests, or jobs enter through driving ports and their adapters.
3. All outbound calls for persistence, messaging, and third-party APIs leave through driven ports and their adapters.
4. Swapping an adapter, such as an in-memory store for a SQL store, must not require changes to the core.
5. Port contracts state identity, timeout, and replay semantics. An ambiguous adapter response must become an explicit core result rather than an undocumented exception or automatic retry.

## Illustrative Snippet

> Illustrative pseudocode — not runnable.

```text
# sketch of the port / adapter boundary

port OrderStore:            # driven port, defined by the core
  function save(order) -> id

core OrderService(store: OrderStore):
  function place(items):
    order = build_order(items)   # pure logic, no SQL here
    return store.save(order)      # talks only to the port

adapter SqlOrderStore implements OrderStore:   # driven adapter
  function save(order):
    return database.insert("orders", order)

adapter InMemoryOrderStore implements OrderStore:  # test adapter
  function save(order):
    return fake_list.append(order)
```

## Basic Recap

The important inversion is not the number of interfaces: it is who defines them. The application names the capabilities its policy needs, and external technology conforms to that vocabulary. This lets tests and new delivery mechanisms exercise the same decisions, but adds mapping and failure-translation work. If every port merely mirrors one vendor client, the cost remains while the inversion provides little value.

## Complex Scenario

A subscription business accepts payments from a web app, a partner API, and an offline reconciliation job. All three paths must apply the same credit-limit and duplicate-payment rules. The core owns contracts for payment storage, a payment provider, and receipt publication; provider-specific authentication and database transactions stay in adapters. A new partner adapter must not change the payment policy.

### Topology and port ownership

**How to read this topology:** all three driving adapters converge on `ChargeSubscription`, so duplicate and credit checks cannot drift by entry point. The core points to its three driven port contracts. SQL, provider, and outbox adapters implement those contracts from outside; the SQL adapter owns payment and outbox rows in one database transaction, and only the provider adapter owns PSP authentication and error classification.

```mermaid
flowchart LR
  Web["Web controller<br/>driving adapter"] -->|translate HTTP command| UseCase[["ChargeSubscription<br/>driving port"]]
  Partner["Partner API adapter"] -->|translate partner command| UseCase
  Job["Reconciliation adapter"] -->|translate offline record| UseCase
  UseCase -->|invoke identical policy| Core["Payment policy core"]
  Core -->|requires payment identity and state| Store[["PaymentStore port"]]
  Core -->|requires charge operation| Provider[["PaymentProvider port"]]
  Core -->|requires durable receipt intent| Receipts[["Receipt port"]]
  SQL["SQL payment adapter"] -->|implements| Store
  SQL -->|owns payment and outbox transaction| DB[("Payments DB and outbox")]
  Outbox["Outbox receipt adapter"] -->|implements| Receipts
  Outbox -->|writes receipt intent| DB
  Relay["Outbox relay"] -->|publishes committed receipts| Queue[("Receipt queue")]
  DB -->|unpublished receipt rows| Relay
  PSP["PSP provider adapter"] -->|implements| Provider
  PSP -->|authenticated charge with stable key| API["Payment provider"]
```

### Timed payment request and ambiguous provider failure

Start with account `A-9` and no existing payment for key `pay-A9-2026-11`. The web client submits `POST /subscriptions/A-9/payments` for `49 USD`. The provider accepts the charge but the response times out, making the first outcome unknown.

**How to read this sequence:** labels `1` through `7` correspond to the walkthrough. The web adapter never calls SQL or the PSP directly, and the core sees neither HTTP nor provider response types. The same stable key reaches both storage and provider. The success branch returns an accepted payment, while the timeout branch records `accepted_unknown` instead of retrying with a new identity.

```mermaid
sequenceDiagram
  participant C as Web Client
  participant W as Web Driving Adapter
  participant U as ChargeSubscription Use Case
  participant P as Payment Policy Core
  participant S as SQL Payment Adapter
  participant D as Payments DB and Outbox
  participant G as PSP Provider Adapter
  participant X as Payment Provider

  C->>W: 1. POST payment A-9 for 49 USD with key pay-A9-2026-11
  W->>U: 2. execute ChargeSubscription plain command
  U->>P: 3. evaluate account A-9 and amount 49 USD
  P-->>U: 4. Credit permitted and new payment allowed
  U->>S: 5. Reserve payment through PaymentStore port
  S->>D: Insert pending P-81 with unique key pay-A9-2026-11
  D-->>S: Pending P-81 committed
  S-->>U: Pending P-81
  U->>G: 6. charge P-81 through PaymentProvider port with same key
  G->>X: Authorize 49 USD with idempotency key pay-A9-2026-11
  alt Provider response confirms acceptance
    X-->>G: Accepted provider charge PSP-7
    G-->>U: Accepted PSP-7 translated to core result
    U->>S: 7. Commit accepted state and receipt outbox through ports
    S->>D: Update P-81 and insert receipt intent atomically
    D-->>S: Accepted state and receipt intent committed
    U-->>W: Accepted P-81 with receipt pending
    W-->>C: 201 Created with payment P-81
  else Provider accepted but response timed out
    X--xG: Timeout after provider-side acceptance
    G-->>U: Ambiguous outcome translated as accepted_unknown
    U->>S: 7. Record accepted_unknown and reconciliation task through port
    S->>D: Store provider key and pending status check
    D-->>S: Reconciliation state committed
    U-->>W: Payment P-81 accepted_unknown
    W-->>C: 202 Accepted with status accepted_unknown
  end
```

1. **Create one business identity.** The web adapter receives the `49 USD` request and preserves `pay-A9-2026-11`; partner and reconciliation adapters would map their own formats to the same command contract.
2. **Enter through the driving port.** `ChargeSubscription` receives plain account, amount, and identity data, not an HTTP request object.
3. **Apply policy once.** The core checks credit and whether this operation is new. It has no knowledge of PSP credentials or SQL transactions.
4. **Return a core decision.** Credit permission is expressed in domain vocabulary, allowing every driving adapter to use the same rule.
5. **Reserve before external effects.** The SQL adapter inserts pending payment `P-81` with a unique key and commits it. A duplicate insert returns the existing result rather than creating another provider call.
6. **Cross the provider boundary safely.** The provider adapter supplies authentication, a bounded two-second timeout, and the original idempotency key. It translates provider responses into core outcomes.
7. **Persist the observable branch.** Confirmed acceptance commits payment state and a receipt outbox record together, producing `201 Created`. An ambiguous timeout commits `accepted_unknown` plus reconciliation evidence, producing `202 Accepted` rather than a false success or an unsafe blind retry.

**Worked outcome:** payment `P-81` has one identity across web, storage, and PSP. The confirmed branch publishes its receipt only after commit. The ambiguous branch later reconciles `pay-A9-2026-11` through a status-query adapter or provider report and then transitions to accepted or failed. The original failure — each adapter retrying with a different provider key — would create duplicate charges, so stable identity and unique storage constraints are part of the boundary contract. Bounded provider timeouts and circuit breaking prevent web workers from waiting indefinitely for receipts.

**Edge cases:** concurrency requires a uniqueness constraint on the payment key, retries require provider-safe replay, and partial failure requires an explicit `accepted_unknown` state for ambiguous provider responses. Ordering between a charge and its receipt should come from outbox records, not adapter timing. If the provider does not support idempotency, reconciliation must precede any repeated charge attempt.

**Sketch** (illustrative pseudocode, not runnable):

```text
port ChargeSubscription:
  execute(command{idempotency_key, account, amount}) -> result

core PaymentPolicy:
  execute(command):
    existing = payments.find_by_key(command.idempotency_key)
    return existing if present
    authorize_credit(command.account, command.amount)
    return payments.record_pending(command)

adapter ProviderGateway:
  charge(pending):
    response = provider.post(charge, key=pending.idempotency_key, timeout=2s)
    return classify(response, timeout_as="accepted_unknown")

recovery:
  on accepted_unknown:
    query_provider_by_original_key()
    reconcile_before_any_new_charge_attempt()
```

## Trade-offs

- **Benefit — replaceable details:** business logic stays independent of frameworks and infrastructure, so adapters are swappable and the core is easy to test.
- **Cost — boundary machinery:** more interfaces, mappings, adapter types, and composition wiring are needed than in plain layering.
- **Cost — distributed failure meaning:** external timeouts and partial commits must be translated deliberately; isolation does not make provider effects transactional with local storage.

## When to Use / When Not to Use

Use when:
- The same nontrivial policy serves web, partner, job, or test entry points and adapter-specific behavior must not drift.
- A provider or database substitution is funded and likely, so a core-owned port is cheaper than rewriting policy during migration.
- Regulatory policy needs deterministic fake-adapter tests plus a smaller set of real adapter contract tests.

Avoid when:
- One fixed web stack and database serve straightforward CRUD; Layered Architecture or direct application services impose less mapping.
- The only motivation is hypothetical future replacement and every proposed port duplicates one concrete client method.
- The immediate need is feature ownership rather than infrastructure substitution; Vertical Slice can localize a capability without creating a full hexagon around it.

## Anti-pattern / Failure Mode

- **Misuse:** defining ports from an adapter's SDK or schema instead of from a core need.
- **Review signal:** core tests import provider error classes, ORM sessions, HTTP responses, or concrete adapter packages.

## Failure Modes / Trade-offs

- **Port proliferation:** every entity gets a repository, notifier, and mapper interface despite having only one plausible implementation. Review signals are one-line ports and tests that only verify mocks.
- **Leaky contracts:** a port exposes SQL transactions, HTTP responses, or provider error classes. The core then changes whenever an adapter changes, defeating the boundary. Require domain-named failure outcomes and contract tests with a second fake implementation.
- **Adapter anarchy:** business rules move into controllers or provider clients because those locations are convenient. Compare identical commands across driving adapters and reject adapter-only policy branches.
- **Practical trade-off:** isolated core tests are fast and infrastructure can evolve independently, but mapping, dependency wiring, and failure translation add real maintenance cost.

**Contract review.** Every port should use domain vocabulary and state its idempotency, transaction, and failure semantics; adapter-specific optional parameters are a leakage warning.

**Composition review.** Keep construction of adapters in one composition root so tests and production cannot accidentally wire different policy dependencies.

**Recovery review.** Reconcile `accepted_unknown` payments with a status-query adapter or provider report instead of letting operators guess whether to retry. Alert on the age of unresolved states and retain the original provider key.

- **Testing trade-off:** fake adapters clarify core behavior, but contract tests against real infrastructure remain necessary for serialization, timeouts, and constraints.
- **Security trade-off:** narrow ports limit exposed credentials, though too many generic pass-through methods can silently grant adapters excessive capability.
- **Diagnostics trade-off:** translation at each boundary improves isolation but requires correlation identifiers on core commands and adapter logs to preserve an end-to-end trace.

### Constraint-based use / avoid

| Constraint | Recommendation |
|---|---|
| Multiple UIs, jobs, or partner APIs sharing rules | **Use** driving ports to keep behavior consistent across entry points. |
| Frequent provider or database replacement | **Use** driven ports where substitution is a demonstrated requirement. |
| Tiny team building short-lived CRUD with one database | **Avoid** a full port per dependency; direct application services are cheaper to understand. |
| Compliance requires deterministic policy tests and audit evidence | **Use** a pure core plus recording fake adapters, while keeping signed audit persistence outside it. |

## Related Patterns

- [Onion](onion.md) — same inward-dependency spirit with the domain model at the center instead of ports.
- [Clean](clean.md) — same isolation goal with stricter concentric rings around entities and use cases.
- [Layered](layered.md) — simpler stacked alternative when you do not need swappable adapters.
- [Test Isolation](../../principles/testing.md#74-test-isolation-principle) — ports make fakes trivial.
- [Modular Monolith Orders](../../practice/modular-monolith-orders.md) — hexagonal boundaries inside one deployable.
