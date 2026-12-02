# Onion Architecture

## Intent

Put the domain model at the center and wrap it in concentric rings so that every dependency points inward toward the model, never outward toward infrastructure.

## When It Helps

- The domain is rich — entities, value objects, and rules deserve protection from UI and persistence concerns.
- Multiple outer concerns such as web UI, background jobs, and several databases orbit one stable core.
- You want infrastructure to be a replaceable outer ring rather than something the domain knows about.

## Structure

**How to read these rings:** source dependencies point from infrastructure toward application services, domain services, and finally the model. Repository interfaces belong to an inner ring, while SQL and HTTP implementations live outside and point inward to implement them. Results can flow back outward at runtime without creating an outward source dependency.

```mermaid
flowchart TB
  subgraph Rings["Onion rings from outer to inner"]
    INFRA["Infrastructure ring<br/>web SQL and messaging adapters"]
    APP["Application services ring<br/>workflow and repository contracts"]
    DOMAIN_SVC["Domain services ring<br/>domain operations"]
    MODEL(["Domain model<br/>entities and value objects"])
  end
  DB[("External database")]
  INFRA -->|maps external input and invokes workflow| APP
  INFRA -->|implements inner repository contract| APP
  INFRA -->|owns SQL and connections| DB
  APP -->|coordinates inward domain operation| DOMAIN_SVC
  DOMAIN_SVC -->|uses only domain concepts| MODEL
  MODEL -.->|forbidden infrastructure import| INFRA
```

- **Deployment unit:** the model and domain services can be a portable library used by hosted and offline applications. Rings do not require separate servers or arbitrary projects for every concept.
- **Communication:** application services translate commands into domain operations and call inner-owned abstractions. Infrastructure supplies implementations and translates technical results without placing clients or sessions inside entities.
- **Data ownership:** the model owns invariants and decision evidence, application services own workflow state and transaction scope, and infrastructure owns persistence rows, network payloads, and provider connections.

## Rules

1. The domain model at the center depends on nothing outside itself.
2. Each ring may depend only on rings inside it — never on an outer ring.
3. Outer rings implement interfaces declared by inner rings, applying dependency inversion at every infrastructure boundary.
4. Cross-cutting concerns such as logging and configuration live in outer rings and are injected inward, never imported by the model.
5. Application services define transaction and recovery boundaries. Network calls should not hold aggregate write transactions open, and unavailable external information must not silently become domain approval.

## Illustrative Snippet

> Illustrative pseudocode — not runnable.

```text
# sketch of the inward-dependency boundary

center DomainModel:             # depends on nothing
  entity Order { items, total }
  rule: total = sum(items) + tax(items)

ring DomainServices:            # depends only on the model
  function price(order: Order):
    return order.total           # pure domain operation

ring ApplicationServices:       # depends inward
  function checkout(cart, store: OrderRepository):
    order = DomainModel.build(cart)
    return store.save(order)     # repository interface declared inside

outer Infrastructure:           # implements inner interfaces
  repository SqlOrders implements OrderRepository:
    function save(order): database.insert("orders", order)
```

## Basic Recap

Onion Architecture protects a model whose behavior should remain executable and explainable without a server, database, or UI. Inner rings define what a workflow needs; outer rings supply technology and record its results. This supports portable policy and replaceable infrastructure, but the extra translations are justified only when the center contains real invariants. Aggregate consistency, offline conflicts, and external availability still require application-level design rather than emerging automatically from inward arrows.

## Complex Scenario

A hospital medication service checks allergies, dosage ranges, and formulary eligibility before a pharmacist approves an order. The domain model must run in bedside devices during network outages, while the hosted application also calls insurance and identity providers. Application services coordinate transactions, but clinical rules remain in the model and domain services. Infrastructure supplies repository and benefits implementations without leaking their types inward.

### Topology and ring ownership

**How to read this topology:** hosted and bedside adapters enter the same application and domain rings. The model contains no repository, network, or identity imports. SQL and benefits adapters point inward to implement application-owned contracts and outward only to operate their own infrastructure. Clinical data and insurance responses remain separate stores with separate consistency outcomes.

```mermaid
flowchart TB
  UI["Pharmacist UI"] -->|approval request| Web["Hosted web adapter<br/>infrastructure ring"]
  Bedside["Offline bedside client"] -->|synchronized command| Offline["Bedside adapter<br/>infrastructure ring"]
  Web -->|plain approval command| App["Application services ring<br/>medication approval workflow"]
  Offline -->|plain offline review command| App
  App -->|evaluate clinical policy| DomainServices["Domain services ring<br/>medication review"]
  DomainServices -->|checks allergies dose and formulary| Model[("Medication domain model")]
  App -->|requires order persistence| Orders[["OrderRepository contract"]]
  App -->|requires eligibility answer| Benefits[["BenefitsGateway contract"]]
  SQL["SQL order repository<br/>infrastructure ring"] -->|implements| Orders
  SQL -->|owns clinical rows and short transactions| DB[("Clinical database")]
  HttpBenefits["HTTP benefits adapter<br/>infrastructure ring"] -->|implements| Benefits
  HttpBenefits -->|deadline and cached snapshot metadata| Insurance["Insurance benefits API"]
  Model -.->|forbidden network or ORM dependency| HttpBenefits
```

### Timed approval request and benefits outage

Start with prescription `Rx-51` at version `4`. A pharmacist submits `POST /medications/Rx-51/approve` with request key `approve-Rx51-v4` and formulary snapshot `F-2026-11`. The patient has no matching allergy and the dose is valid. During the request, the regional benefits API stops answering within 700 ms, but a cached eligibility snapshot is 26 hours old.

**How to read this sequence:** labels `1` through `7` match the walkthrough. Domain evaluation receives only domain data and never calls Insurance. The benefits call occurs outside the write transaction. A live eligibility answer permits approval, while a timeout produces a clinically reviewed but benefits-pending state rather than automatic approval.

```mermaid
sequenceDiagram
  participant P as Pharmacist
  participant W as Hosted Web Adapter
  participant A as Medication Application Service
  participant S as Medication Domain Service
  participant M as Medication Domain Model
  participant R as SQL Order Repository
  participant D as Clinical Database
  participant B as HTTP Benefits Adapter
  participant I as Insurance Benefits API

  P->>W: 1. POST approve Rx-51 version 4 with key approve-Rx51-v4
  W->>A: 2. approve plain command with formulary F-2026-11
  A->>R: 3. load Rx-51 through OrderRepository before write transaction
  R->>D: Read order version 4 and patient clinical data
  D-->>R: Rx-51 version 4 and patient record
  R-->>A: Domain order and patient data
  A->>S: 4. evaluate order patient and formulary snapshot
  S->>M: 5. check allergies dosage and formulary rules
  M-->>S: Clinically safe with rule evidence
  S-->>A: Clinical review passed with snapshot F-2026-11
  A->>B: 6. check eligibility through BenefitsGateway outside write transaction
  B->>I: Request Rx-51 eligibility with 700 ms deadline
  alt Live eligibility confirmed
    I-->>B: Eligible with live benefits snapshot
    B-->>A: Eligible with live source metadata
    A->>R: 7. save approved Rx-51 version 5 with request key
    R->>D: Conditional update from version 4 in short transaction
    D-->>R: Approved version 5 committed
    R-->>A: Approved version 5
    A-->>W: Approved with clinical and live benefits evidence
    W-->>P: 200 OK with approved Rx-51 version 5
  else Benefits deadline expires
    I--xB: Benefits request exceeds 700 ms
    B-->>A: Benefits unavailable with cached snapshot age 26 hours
    A->>R: 7. save clinically_reviewed benefits_pending version 5
    R->>D: Conditional update with request key and snapshot metadata
    D-->>R: Pending version 5 committed without approval
    R-->>A: Benefits-pending version 5
    A-->>W: Clinical review passed and insurance confirmation pending
    W-->>P: 202 Accepted with benefits_pending and stale snapshot warning
  end
```

1. **Identify the approval attempt.** The web adapter receives `Rx-51`, expected version `4`, and stable key `approve-Rx51-v4`. Identity providers and HTTP authentication stay outside the model.
2. **Translate into the application ring.** The application service receives plain clinical command data and the formulary snapshot ID, not a web session.
3. **Load without holding a write transaction.** The SQL repository returns the domain order and patient data. It does not keep a database transaction open while later network work runs.
4. **Coordinate clinical evaluation.** The application service invokes MedicationReview with the order, patient, and formulary snapshot.
5. **Keep policy in the center.** The model checks allergies, dosage, and formulary rules using domain values only. Its successful result is clinical evidence, not proof of insurance eligibility.
6. **Isolate external availability.** The HTTP benefits adapter applies the 700 ms deadline and reports live or cached source metadata. Because this call is outside the write transaction, a stall cannot retain a clinical database connection for the whole wait.
7. **Commit a truthful state.** Live eligibility allows approved version `5` and `200 OK`. A timeout saves `clinically_reviewed` plus `benefits_pending`, records the 26-hour snapshot age, and returns `202 Accepted`. It never converts missing benefits evidence into approval.

**Worked outcome:** the hosted pharmacist sees either an approved order with live clinical and benefits evidence or a pending order that clearly requires insurance confirmation. Database writes remain short, request identity prevents duplicate state transitions, and the 26-hour cached snapshot is visible for review. The bedside adapter can execute the same clinical model during a network outage, while synchronization remains an outer-ring responsibility.

**Failure walkthrough before correction:** when the benefits API stalls and application workers wait while holding database transactions open, hosted approvals exhaust their connection pool. Bedside checks remain unaffected only if the domain is free of network clients. The corrected flow places benefits calls outside the write transaction, uses short deadlines and bounded concurrency, and exposes cached eligibility age. It never turns an unavailable benefit answer into automatic clinical approval.

**Edge cases:** concurrent prescription edits need aggregate versions, retries need stable request identity, and partial failure must distinguish a saved clinical order from an unconfirmed insurance claim. Offline synchronization also needs conflict rules based on clinical timestamps and reviewer decisions. Cached formulary or benefits data must record its source and age so later reviewers can interpret the decision.

**Sketch** (illustrative pseudocode, not runnable):

```text
center Model:
  MedicationOrder.check(allergies, dose_limits)  # no imports outside domain

inner DomainServices:
  MedicationReview.evaluate(order, patient, formulary_snapshot)

ring Application:
  approve(command, orders: OrderRepository, benefits: BenefitsGateway):
    order = orders.load(command.id, expected_version=command.version)
    review = MedicationReview.evaluate(order, command.patient, command.snapshot)
    eligibility = benefits.check_outside_write_transaction(order)
    state = approved if eligibility.live_confirmed else benefits_pending
    orders.save(order.record_review(review, eligibility, state))

outer Infrastructure:
  HttpBenefits implements BenefitsGateway:
    deadline: 700ms
    fallback: cached_snapshot_with_age
    unavailable_never_means_clinically_approved: true
```

## Trade-offs

- **Benefit — portable policy:** the domain model stays pure and stable while UI and infrastructure churn around it, allowing the same rules to run hosted, offline, and in fast tests.
- **Cost — ring maintenance:** several interfaces and representation mappings are heavyweight when the domain is thin.
- **Cost — workflow complexity:** separating clinical, persistence, and benefits concerns makes partial states explicit, which requires more application design and user-facing status handling.

## When to Use / When Not to Use

Use when:
- Rich invariants must be portable across hosted, offline, batch, or test environments without dragging infrastructure into the model.
- Domain experts need explainable decision outputs whose evidence can outlive a specific ORM, UI, or provider.
- Clean Architecture's ring discipline fits, but naming the center as a domain model better reflects the team's modeling focus than separating entities from use cases.

Avoid when:
- A UI-driven forms application has little invariant logic; MVC, MVP, MVVM, or a simple Layered application service is cheaper.
- The only requirement is replaceable providers rather than a rich domain core; Hexagonal Architecture can supply ports without prescribing domain-service rings.
- Rings would contain mostly mappers around an ORM model; simplify the design or invest in actual domain modeling before adding more boundaries.

## Anti-pattern / Failure Mode

- **Misuse:** letting application workflows or infrastructure annotations leak into domain entities while retaining decorative ring names.
- **Review signal:** the domain package imports a repository implementation, ORM session, HTTP client, or application service and cannot execute offline in a plain test.

## Failure Modes / Trade-offs

- **Decorative rings:** every ring contains interfaces and mappers but the center has no meaningful rules. This creates navigation cost without protecting a domain.
- **ORM-centered model:** persistence annotations, lazy loading, and framework sessions leak into entities, making offline or unit execution depend on infrastructure. Test construction and evaluation with no database context.
- **Outer-ring policy:** insurance or dosage decisions migrate into controllers and SQL stored procedures. Divergent behavior between bedside and hosted clients is the review signal.
- **Evolution trade-off:** inward dependencies support durable policy and replaceable technology, but cross-ring mapping can obscure simple workflows and inflate small changes.

**Ring review.** A dependency report should prove that model and domain-service code compile without application or infrastructure packages, not merely avoid importing a web controller.

**State review.** Aggregate boundaries determine what can change atomically; expecting one transaction to cover every clinical system would push infrastructure concerns into the model. Record external confirmation as separate workflow evidence.

**Safety review.** Record whether a decision used live, cached, or offline formulary data so later reviewers can interpret the same outcome correctly. Alert on stale snapshots and benefits-pending age rather than hiding fallback success in adapter logs.

- **Modeling trade-off:** rich entities protect invariants but require domain expertise and ongoing collaboration with the people who own clinical policy.
- **Persistence trade-off:** translating between aggregates and database rows adds code, yet reusing ORM objects as the center makes lazy loading part of domain behavior.
- **Consistency trade-off:** cached eligibility improves availability, but its freshness and clinical authority must be explicit rather than hidden in infrastructure fallback logic.

### Constraint-based use / avoid

| Constraint | Recommendation |
|---|---|
| Complex clinical, financial, or engineering invariants | **Use** a rich center so rules can be exercised without infrastructure. |
| Offline clients must reuse the same policy | **Use** a portable domain core and keep synchronization in outer rings. |
| Small team delivering mostly forms and reports | **Avoid** deep rings until domain behavior justifies their maintenance. |
| Compliance requires explainable decisions, not just stored outcomes | **Use** explicit domain review outputs with rule and snapshot versions recorded by the application ring. |

## Related Patterns

- [Hexagonal](hexagonal.md) — centers on ports and adapters rather than a domain-model core, but shares inward dependencies.
- [Clean](clean.md) — nearly the same ring idea with entities and use cases named as the inner layers.
- [Layered](layered.md) — simpler horizontal alternative when a rich domain core is overkill.
- [Dependency Rule](../../principles/architecture.md#22-dependency-rule) — the rule onion enforces.
