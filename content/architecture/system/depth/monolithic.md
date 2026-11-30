# Monolithic Architecture — Depth

> Main page: [monolithic](../monolithic.md).

## Basic Recap

A monolith packages its user interface, business capabilities, and data access into one deployable application. Internal calls remain in-process and modules commonly share one database. Replicas run the same artifact, which keeps deployment, transactions, and debugging comparatively simple. The pattern trades independent scaling and fault isolation for low operational overhead.

## Complex Scenario

A municipal permitting system runs applicant pages, staff review, payments, and monthly compliance reports in one application. Most requests are short, but a year-end report scans permit history and builds large in-memory summaries. The same database and runtime serve every workload. The operations team must absorb reporting demand without turning the whole product into separate services.

```mermaid
flowchart TB
  Applicants["Applicants"] --> LB["Load balancer"]
  Staff["Permit staff"] --> LB
  LB --> App1["Permit application replica A"]
  LB --> App2["Permit application replica B"]
  App1 --> Modules["UI, review, payments, reporting modules"]
  App2 --> Modules
  Modules --> DB[("Primary permit database")]
  Modules --> Files[("Document storage")]
  Reporter["Scheduled report trigger"] --> Modules
```

**Failure walkthrough.** A tenfold increase in requested reports consumes heap and database connections until applicant requests time out; one out-of-memory termination also removes payment capacity on that replica. Mitigate with a bounded report queue, streaming instead of in-memory aggregation, per-workload connection pools, and a small always-on request reserve. If reporting remains disruptive, run the same artifact with report-only routing and resource limits rather than immediately splitting domain services.

**Edge cases** — concurrent staff edits need record versions, payment retries need idempotency, and partial failure needs a durable report checkpoint. Memory pressure is a cross-module concern because every module shares the process heap.

**Sketch** (illustrative pseudocode, not runnable):

```text
deployment permit-app:
  artifact: permits-2026.11
  request_replicas: 3
  report_replicas: 1
  shared_database: permits_primary

report_worker:
  queue: compliance-reports
  concurrency: 2
  result_streaming: true
  checkpoint_every: 1000_permits
  db_pool: 4

request_path:
  reserved_db_connections: 12
  payment_idempotency: required
```

## Failure Modes / Trade-offs

- **Big-ball-of-mud drift:** unrestricted imports and shared tables erase module ownership, making a small change require system-wide knowledge.
- **Coarse failure domain:** a leak, deadlock, or CPU-heavy task in one feature harms unrelated features because runtime resources are shared.
- **Deployment congestion:** every fix ships the entire artifact, so a large team serializes releases and expands rollback scope.
- **Operational trade-off:** one pipeline and local calls are inexpensive to understand, but scaling replicates idle capabilities alongside busy ones.

**Capacity review.** Load-test reports and applicant traffic together, because separate benchmarks hide contention for heap, worker pools, caches, and database connections.

**Recovery review.** A replica restart must resume queued reports and preserve payment idempotency; running one artifact does not automatically make recovery atomic.

**Ownership review.** Even without service boundaries, assign modules to code owners and forbid direct cross-feature table writes to keep future changes understandable.

- **Data trade-off:** one database supports easy joins and transactions, but large reports can block online writes and broad credentials increase the impact of a flaw.
- **Release trade-off:** a single rollback is conceptually simple, yet reverting the artifact may revert unrelated urgent features at the same time.
- **Scaling trade-off:** adding replicas is effective until one database or shared external dependency becomes the actual bottleneck.

### Constraint-based use / avoid

| Constraint | Recommendation |
|---|---|
| Team of 1–8 with uncertain product boundaries | **Use** a monolith; refactoring in one codebase is cheaper than premature distribution. |
| Limited operations budget and no 24/7 platform team | **Use** one well-instrumented deployment with managed database backups. |
| Strict latency for checkout beside heavy analytics | **Use cautiously:** isolate workload resources, or **avoid** one runtime if isolation cannot meet the budget. |
| Compliance demands independent payment certification and release cadence | **Avoid** a single deployment for that scope when certification boundaries cannot be isolated. |