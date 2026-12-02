# Monolithic

## Intent

One codebase, one executable, one deployment: the whole system ships and runs as a single unit.

## When It Helps

- A small team (roughly 1–8 developers) building the first version of a product.
- The domain boundaries are still unclear and likely to shift.
- Operational simplicity matters more than independent scaling of parts.

## Structure

**How to read this topology:** every request enters the same deployable, and arrows between modules are in-process calls. All modules may use the shared data-access contract, but none deploys, scales, or owns a database independently.

```mermaid
flowchart TB
  Clients["Clients"] -->|single external entry point| App["Single application<br/>one deployable artifact"]
  App -->|in-process call| UI["UI module"]
  App -->|in-process call| Logic["Business logic module"]
  UI -->|allowed application call| Logic
  Logic -->|allowed persistence contract| DataAccess["Data-access module"]
  DataAccess -->|shared application writes| DB[("Shared database")]
```

- **Deployment unit:** one binary, container, or package; every replica runs every module.
- **Communication:** modules call one another in process, while external clients use one application entry point.
- **Data ownership:** the application owns one shared database. Module-level ownership requires additional discipline and is not supplied by this topology.

## Rules

1. All modules ship together — no module may be deployed or versioned alone.
2. Cross-module calls stay in-process; do not add network hops inside the monolith.
3. All data access goes through the data-access module, never directly from UI code.
4. Scaling means replicating the entire application behind a load balancer.

## Illustrative Snippet

> Illustrative pseudocode — not runnable.

```text
# sketch: one deployable, modules call each other in-process
deployable: shop-app v1.4
  modules: [web-ui, catalog, checkout, data-access]

request -> web-ui -> catalog.list_items()
request -> web-ui -> checkout.place_order()
checkout.place_order() -> data-access.save(order)
```

## Basic Recap

The architecture makes the application process the unit of release, capacity, and failure. Local calls and shared transactions keep everyday change inexpensive, but resource isolation stops at that process boundary: extra capacity contains idle features too, and a runtime fault can remove unrelated capabilities together.

## Complex Scenario

A municipal permitting system runs applicant pages, staff review, payments, and monthly compliance reports in one application. Most requests are short, but a year-end report scans permit history and builds large summaries. At 09:00, scheduler request `R-88` coincides with a tenfold report burst while applicant `P-17` must still be accepted. The team wants to preserve request capacity without immediately splitting domain services.

### Topology and ownership

**How to read this topology:** request-only and report-only routing select roles for replicas of the *same* artifact, not different deployables. Each role has a bounded database pool, but all roles share the primary database and document store; no module can be scaled or recovered alone.

```mermaid
flowchart TB
  Applicants["Applicants"] -->|permit submissions| LB["Load balancer<br/>role-based routing"]
  Staff["Permit staff"] -->|review and payments| LB
  Scheduler["Report scheduler"] -->|report requests| LB
  LB -->|reserved request capacity| WebA["Permit app replica A<br/>UI + review + payments + reporting"]
  LB -->|reserved request capacity| WebB["Permit app replica B<br/>same complete artifact"]
  LB -->|bounded report route| ReportA["Permit app report replica<br/>same complete artifact"]
  Scheduler -->|durably enqueues work| Queue[("Bounded report queue")]
  ReportA -->|leases and checkpoints| Queue
  WebA -->|request pool writes| DB[("Shared primary permit DB")]
  WebB -->|request pool writes| DB
  ReportA -->|report pool reads| DB
  WebA -->|application documents| Files[("Shared document storage")]
  ReportA -->|report output| Files
```

### Timed report-saturation walkthrough

**How to read this sequence:** labels `1` through `7` match the narrative below. Queue admission is a decision point, applicant traffic uses reserved capacity, and redelivery resumes the same report after a whole-process failure.

```mermaid
sequenceDiagram
  participant S as Report Scheduler
  participant L as Load Balancer
  participant Q as Bounded Report Queue
  participant R as Report Replica
  participant A as Applicant
  participant W as Request Replica
  participant D as Shared Permit DB
  participant O as Operations

  S->>L: 1. 09:00 submit year-end report R-88
  L->>Q: 2. Enqueue R-88 if below capacity
  alt Queue has capacity
    Q-->>L: Accepted
    L-->>S: 202 Accepted
  else Queue full
    Q-->>L: Capacity exceeded
    L-->>S: 503 with Retry-After
  end
  R->>Q: 3. Lease R-88 and resume checkpoint zero
  R->>D: Stream 1000 permits through report pool
  A->>L: 4. Submit permit P-17 during tenfold report burst
  L->>W: Route to reserved request capacity
  W->>D: 5. Insert P-17 with version 1 in request pool
  D-->>W: Committed
  W-->>A: 201 Created
  Note over R: Report demand exhausts shared process heap
  R--xQ: 6. Replica terminates before lease acknowledgment
  Q->>R: Redeliver R-88 after visibility timeout
  R->>Q: Resume at last durable checkpoint
  O->>L: 7. Add complete application replicas and keep request reserve
  Note over O,R: Every added replica contains all modules
```

1. **Start with durable work.** The scheduler submits `R-88`; the response must distinguish accepted queued work from completed report output.
2. **Admit or shed explicitly.** Below the queue cap, the scheduler receives `202`. At the cap, it receives `503` with retry metadata instead of creating unbounded in-process work.
3. **Bound report resources.** A report-role replica leases `R-88`, streams batches through a small pool, and records checkpoints so it does not hold the whole report in heap.
4. **Protect the interactive path.** During the burst, the load balancer sends `P-17` to reserved request capacity rather than behind queued reports.
5. **Commit the applicant result independently.** `P-17` commits with a record version and returns `201`; this success does not imply that `R-88` has finished.
6. **Recover at the process boundary.** If heap exhaustion terminates the report replica before lease acknowledgment, the queue redelivers after its visibility timeout. A replacement resumes from the last checkpoint rather than claiming partial output.
7. **Scale the actual deployment unit.** Operations adds replicas of the full permit artifact and preserves the request reserve. This restores capacity but also replicates idle modules, and it cannot fix a saturated shared database.

**Worked outcome:** `P-17` remains observable as committed while `R-88` is either queued, resumed, or complete. A full queue produces backpressure rather than hidden latency, and a crashed report process loses neither its durable request nor its last checkpoint. The remaining limit is coarse fault and capacity isolation: report-only routing reduces contention but does not create independently deployable modules.

**Edge cases:** concurrent staff edits need record versions, payment retries need idempotency keys, and report checkpoints must be committed after their corresponding output batch. Queue visibility must exceed a healthy batch duration. Request and report pools prevent one workload from consuming every connection, but shared locks, storage, cache, and CPU still require mixed-load testing. If the database is the bottleneck, adding full replicas increases contention rather than capacity.

**Sketch** (illustrative pseudocode, not runnable):

```text
deployment permit-app:
  artifact: permits-2026.11
  request_replicas: 3
  report_replicas: 1
  shared_database: permits_primary
  scaling_unit: complete_artifact

report_queue:
  capacity: 100
  admission: reject_with_retry_after_when_full
  visibility_timeout: greater_than_batch_timeout

report_worker:
  concurrency: 2
  result_streaming: true
  transaction:
    write_output_batch()
    checkpoint_every: 1000_permits
  db_pool: 4

request_path:
  reserved_db_connections: 12
  record_version: required
  payment_idempotency: required
```

## Trade-offs

- Benefit: simplest to build, test, and deploy — one pipeline, one artifact, and easy end-to-end debugging.
- Benefit: in-process calls keep latency low and refactoring across modules cheap while the product is young.
- Cost: scaling is coarse — a busy checkout path forces replication of the entire app, wasting resources.
- Cost: a single failure or slow dependency can take down everything, and the codebase gets harder to split as it grows.

## When to Use / When Not to Use

Use when:
- Mixed workloads meet their service-level objectives under a combined load test with bounded pools and queues, making one pipeline and transactional storage cheaper than distribution.
- Changes routinely span several capabilities, or the team cannot yet staff separate on-call and data-migration ownership for each capability.

Avoid when:
- A measured hot path needs substantially more capacity than the rest and full-artifact replication is more expensive than extracting a well-bounded module.
- A capability requires an independent rollback, availability target, security certification, or release cadence that a shared artifact cannot provide; enforce module boundaries first, then extract only that capability.
- The shared database or runtime remains above its safe utilization ceiling after workload isolation, because more identical replicas will worsen contention.

## Anti-pattern / Failure Mode

- **Misuse:** treating one deployable as permission for unrestricted imports and shared-table access.
- **Review signal:** a feature change or resource spike requires unrelated teams to debug, release, or recover the whole application.

## Failure Modes / Trade-offs

- **Boundary erosion:** direct imports and cross-feature writes turn a small change into system-wide knowledge. Assign code owners and dependency tests even when service extraction is not planned.
- **Resource contagion:** leaks, heap pressure, blocked worker pools, and slow dependencies cross module lines. Reserve critical capacity, but recognize that routing and pools do not isolate a process crash.
- **False elastic ceiling:** horizontal replication works only while the database, external providers, and shared caches retain headroom. Test applicant and report traffic together and scale against the limiting resource.
- **Unsafe background recovery:** a queue improves admission control, not atomicity. Checkpoint output batches, expire leases, and test redelivery alongside payment idempotency before claiming recoverability.
- **Release congestion:** one rollback can revert unrelated urgent fixes, and schema changes may constrain rollback further. Keep migrations compatible and measure release contention before accepting more teams on the artifact.
- **Broad data exposure:** shared transactions and joins are convenient, but broad credentials and reporting scans enlarge both security impact and online-write contention.

### Constraint-based use / avoid

| Constraint | Recommendation |
|---|---|
| Team of 1–8 with uncertain product boundaries | **Use** a monolith; refactoring in one codebase is cheaper than premature distribution. |
| Limited operations budget and no 24/7 platform team | **Use** one well-instrumented deployment with managed database backups. |
| Strict latency for checkout beside heavy analytics | **Use cautiously:** isolate workload resources, or **avoid** one runtime if isolation cannot meet the budget. |
| Compliance demands independent payment certification and release cadence | **Avoid** a single deployment for that scope when certification boundaries cannot be isolated. |

## Related Patterns

- [Modular Monolith](modular-monolith.md) — keeps one deployment but enforces strict module boundaries as a stepping stone out.
- [Microservices](microservices.md) — splits the monolith into independently deployable services when teams and scale demand it.
- [Serverless](serverless.md) — removes server management entirely, opposite extreme from managing one server app yourself.
- [Single Source of Truth](../../principles/development.md#90-single-source-of-truth-ssot) — one codebase, one truth.
- [Layered](../application/layered.md) — typical in-process structure.