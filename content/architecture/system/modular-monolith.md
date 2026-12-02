# Modular Monolith

## Intent

Keep a single deployable for operational simplicity while enforcing strict internal module boundaries so the system can evolve or split later.

## When It Helps

- The team is growing (roughly 8–30 developers) and stepping on each other's code.
- You suspect services will be needed eventually but the boundaries are not proven yet.
- You want independent development streams without paying for distributed operations today.

## Structure

**How to read this topology:** all modules ship in one artifact, but dependencies may cross only the named public APIs. Each module writes its own schema; arrows never grant another module table access, and the small shared kernel contains contracts rather than business data.

```mermaid
flowchart TB
  Clients["Clients"] -->|single entry point| Gateway["Single application gateway<br/>one deployable artifact"]
  Gateway -->|application call| Orders["Orders module"]
  Gateway -->|application call| Catalog["Catalog module"]
  Gateway -->|application call| Billing["Billing module"]
  Orders -->|declared contract only| Kernel["Shared kernel<br/>types and public contracts"]
  Catalog -->|declared contract only| Kernel
  Billing -->|declared contract only| Kernel
  Orders -->|exclusive orders writes| OrdersDB[("Orders schema")]
  Catalog -->|exclusive catalog writes| CatalogDB[("Catalog schema")]
  Billing -->|exclusive billing writes| BillingDB[("Billing schema")]
  Orders -->|public query only<br/>no billing tables| BillingAPI[["Billing public API"]]
  BillingAPI --> Billing
```

- **Deployment unit:** one artifact contains every module, so releases and runtime scaling remain shared.
- **Communication:** synchronous in-process calls use public APIs; secondary reactions may use explicit in-process events with durable recovery.
- **Data ownership:** a module exclusively writes its tables or schema. Other modules use its contract rather than joins, repositories, or entity internals.

## Rules

1. Modules may depend only on another module's declared public API, never on its internals.
2. No shared mutable state between modules except through explicit APIs or events.
3. Each module owns its data — cross-module queries go through the owner, not direct table joins.
4. All modules version and deploy together; extraction to a service must not require rewriting callers.

## Illustrative Snippet

> Illustrative pseudocode — not runnable.

```text
# sketch: enforced module boundary
module orders:
  public: place_order(cart) -> order
  private: tables orders, order_lines

module billing:
  public: charge(order) -> receipt
  private: tables invoices, payments

# allowed:
billing.charge(orders.place_order(cart))

# forbidden:
billing.read_table(orders.order_lines)  # must call orders API
```

## Basic Recap

Module APIs and owned schemas turn domain ownership into buildable and testable constraints while leaving release and runtime operations centralized. The payoff is safer parallel change and a credible extraction seam. Folder structure alone buys neither: dependency tests, database permissions, explicit transaction contracts, and recoverable event dispatch are what prevent the boundaries from collapsing.

## Complex Scenario

An education platform contains enrollment, billing, course delivery, and identity modules in a single deployable. At 10:00, learner `L-42` requests course `C-9` with unlock key `U-17` just after billing renames an internal table. One minute later, refund `R-77` must revoke that access during a refund burst. A previous implementation imported billing's repository and let billing call enrollment internals, creating a cycle; the replacement must preserve ownership and leave billing extractable without changing callers.

### Topology and ownership

**How to read this topology:** enrollment can depend on billing's public query, and course delivery can depend on enrollment's public API, but neither may open another module's schema. Billing commits refunds and outgoing events in its own schema. The dispatcher and every module still run and release inside the same application artifact.

```mermaid
flowchart TB
  Learners["Learner web app"] -->|unlock course| Entry["Single education application<br/>one deployable artifact"]
  Staff["Staff admin"] -->|refund request| Entry
  Entry --> Enrollment["Enrollment module"]
  Entry --> Billing["Billing module"]
  Entry --> Courses["Course delivery module"]
  Entry --> Identity["Identity module"]
  Enrollment -->|EntitlementQuery contract only| BillingAPI[["Billing public API"]]
  BillingAPI --> Billing
  Courses -->|AccessQuery contract only| EnrollmentAPI[["Enrollment public API"]]
  EnrollmentAPI --> Enrollment
  Enrollment -->|exclusive enrollment writes| ESchema[("Enrollment schema")]
  Billing -->|exclusive billing writes + outbox| BSchema[("Billing schema")]
  Courses -->|exclusive course writes| CSchema[("Course schema")]
  Dispatcher["Durable in-process event dispatcher"] -->|reads unpublished events| BSchema
  Dispatcher -->|RefundCompleted public event| Enrollment
```

### Timed entitlement and refund walkthrough

**How to read this sequence:** labels `1` through `8` correspond to the narrative. The billing table rename stays behind its API, entitlement activity is an explicit decision, and the outbox recovers revocation when the shared process stops after committing a refund.

```mermaid
sequenceDiagram
  participant L as Learner L-42
  participant G as Application Entry
  participant E as Enrollment Module
  participant B as Billing Public API
  participant D as Billing Schema
  participant S as Enrollment Schema
  participant X as Event Dispatcher
  participant O as Operations

  L->>G: 1. 10:00 unlock C-9 with key U-17
  G->>E: UnlockCourse(L-42, C-9, U-17)
  E->>B: 2. EntitlementQuery.active(L-42, C-9)
  B->>D: 3. Read renamed billing table only
  D-->>B: Entitlement version 18
  alt Entitlement active
    B-->>E: Active at version 18
    E->>S: 4. Insert unlock once with key U-17
    S-->>E: Committed
    E-->>L: 200 Course unlocked
  else Entitlement inactive
    B-->>E: Inactive
    E-->>L: 409 Entitlement required
  end
  B->>D: 5. 10:01 commit refund R-77 + RefundCompleted
  B--xX: 6. Process stops before event dispatch
  X->>D: 7. Restart reads unpublished RefundCompleted
  X->>E: Deliver refund R-77 with version 19
  E->>S: Revoke once by refund ID and mark event dispatched
  E-->>X: Acknowledge durable revocation
  O->>G: 8. Scale or roll back the complete application artifact
  Note over O,B: Billing cannot scale or roll back alone until extracted
```

1. **Identify one business request.** `UnlockCourse(L-42, C-9)` carries stable key `U-17`, so a client retry cannot create a second enrollment.
2. **Cross only the public seam.** Enrollment calls `EntitlementQuery`; it imports no billing repository and holds no billing transaction.
3. **Hide internal data change.** Billing reads its renamed table and returns entitlement version `18`. If inactive, enrollment returns `409` and writes nothing; if active, it can make its own decision.
4. **Write through the owner.** Enrollment inserts `U-17` once in its schema and returns `200` only after that commit. Billing's schema remains invisible to the caller.
5. **Commit refund and recovery evidence together.** At 10:01, billing atomically commits `R-77` and `RefundCompleted` version `19`; an in-memory post-commit event alone would be insufficient.
6. **Expose the partial failure.** The shared process stops before dispatch. The refund is durable, but access is not yet revoked, so operators must treat the unpublished event as pending work rather than assume completion.
7. **Replay the reaction safely.** After restart, the dispatcher reads the outbox and enrollment applies `revoke_once(R-77)` before marking dispatch. A crash may redeliver, but the unique refund ID prevents duplicate effects.
8. **Respect the deployment boundary.** Capacity restoration and rollback still affect enrollment, billing, identity, and course delivery together. Billing can later move behind the same public contract only after its data, migrations, configuration, and operational ownership move with it.

**Worked outcome:** the billing rename does not break enrollment, `U-17` creates at most one unlock, and `R-77` eventually revokes it once despite a process failure. Dependency tests prove there is no repository cycle, while database permissions prove there are no cross-schema writes. The observable consistency window is between billing's commit and enrollment's acknowledgment; extraction readiness does not provide independent scaling before the deployment boundary actually changes.

**Edge cases:** concurrent refunds need per-learner ordering or entitlement versions, and an old event must not undo a newer enrollment. Outbox publication and enrollment's revocation acknowledgment need idempotent state transitions. A synchronous public query must document timeout, transaction, and lock behavior even though it is in process. If an event is dispatched only after an independent billing commit, the product must expose revocation as pending rather than imply one atomic cross-module transaction.

**Sketch** (illustrative pseudocode, not runnable):

```text
module billing:
  public:
    EntitlementQuery.active?(learner_id, course_id) -> {active, version}
    events: RefundCompleted{refund_id, learner_id, version}
  owns: billing_schema.*
  on_refund:
    transaction:
      commit_refund_once(refund_id)
      outbox.insert(RefundCompleted)

module enrollment:
  depends_on: [billing.public, identity.public]
  owns: enrollment_schema.*
  unlock: insert_once(unlock_key = U-17)
  on RefundCompleted:
    transaction:
      revoke_once(refund_id, learner_id, event.version)
      inbox.mark_dispatched(event.refund_id)

dispatcher:
  on_restart: publish_unpublished_outbox_rows()
  acknowledgment: durable_only_after_owner_commit

architecture_test:
  require: acyclic_public_dependencies
  forbid: [cross_module_table_access, repository_imports]
  extraction_gate: [owned_migrations, owned_config, independent_runbook]
```

## Trade-offs

- Benefit: scales development — teams work in parallel inside clear boundaries without distributed-system overhead.
- Benefit: extraction is cheap later: a module with a clean API and owned data can become a service with minimal rewiring.
- Cost: boundary discipline needs tooling and reviews; without enforcement it decays back into a tangled monolith.
- Cost: runtime scaling is still all-or-nothing since every module ships in one process, and a faulty module can crash its neighbors.

## When to Use / When Not to Use

Use when:
- A plain monolith has measurable merge contention or unclear ownership, but one deployment still meets capacity, recovery, and compliance objectives.
- A candidate service boundary can first be proven with consumer-tested APIs, owned migrations, and forbidden cross-schema access; extraction then becomes an operational change rather than a domain redesign.

Avoid when:
- A capability already needs independent deployment, rollback, availability, or scaling; keeping it in the artifact only delays the required operational boundary.
- Teams will not enforce dependency rules in builds and database permissions. In that environment, a simpler monolith is more honest, while service extraction would merely publish tangled internals over a network.
- Public APIs still assume one atomic transaction across many modules and the product cannot accept either that shared commit scope or an explicit eventual-consistency contract.

## Anti-pattern / Failure Mode

- **Misuse:** declaring module ownership while allowing repositories, entities, or tables to bypass public contracts.
- **Review signal:** the build cannot draw an acyclic public dependency graph or a module test needs another module's implementation and schema.

## Failure Modes / Trade-offs

- **Namespace-only boundaries:** package names hide shared entities and mutable singletons until integration fails. Fail builds on forbidden imports and use separate database users to enforce write ownership.
- **Synchronous call webs:** public APIs can still form deep chains and cycles. Keep immediate decisions narrow, publish durable facts for secondary reactions, and document the locks and timeout budget of every cross-module query.
- **Lost local events:** dispatching only in memory after a commit makes a process stop lose required reactions. Store recovery evidence atomically and make consumers idempotent.
- **Premature extraction:** moving a module without its migrations, configuration, metrics, and on-call ownership turns local coupling into distributed coupling. Prove the data and contract seam before changing deployment.
- **Shared-runtime ceiling:** focused module tests do not isolate heap, connection pools, middleware, releases, or rollback. Retain full-process tests and mixed-load capacity tests.
- **Credential trade-off:** module-specific database users strengthen ownership and separation of duties, but add secret rotation and migration coordination that must have named owners.

### Constraint-based use / avoid

| Constraint | Recommendation |
|---|---|
| Team of 8–30 with increasingly clear domain ownership | **Use** explicit module APIs, owned schemas, and dependency tests. |
| Small infrastructure budget with future service extraction likely | **Use** one deployment now; extract only modules with proven scaling or release needs. |
| Hard requirement that billing deploy without enrolling changes | **Avoid** a monolith for that capability because deployment independence is the constraint. |
| Compliance requires separation of duties but not separate runtimes | **Use** module-owned credentials and reviewed APIs, backed by database permissions and audit tests. |

## Related Patterns

- [Monolithic](monolithic.md) — the simpler starting point this pattern adds discipline to.
- [Microservices](microservices.md) — the natural next step once a module's boundary and load justify independent deployment.
- [CQRS + Event Sourcing](cqrs-event-sourcing.md) — can be applied inside one module to separate its reads from its writes.
- [Modular Monolith Orders](../../practice/modular-monolith-orders.md) — extraction-ready exercise.
- [Common Closure](../../principles/architecture.md#32-common-closure-principle-ccp) — co-locate what changes together.