# Distributed Systems Principles

Use these entries together rather than as isolated rules: timeouts bound waiting, retries handle selected transient failures, idempotency makes those retries safe, circuit breakers reduce load during sustained failure, and consistency choices determine what answers are acceptable.

## 34. CAP Theorem

**Definition.** During a network partition, a distributed data system cannot guarantee both linearizable consistency and availability for every request; it must reject or delay some work, or allow divergent answers.

**Rationale.** When two replicas cannot communicate, accepting writes on both sides lets their states diverge, while refusing one side's writes preserves the chosen consistency guarantee by sacrificing availability for those requests. CAP applies specifically to partition behavior, not a general permission to abandon one property everywhere.

**Example.** Two regions each see inventory `stock=1` but cannot communicate. A consistency-preferring system allows only the authoritative region to sell the item and rejects the other region's order. An availability-preferring system accepts both orders locally, then must reconcile an oversell. The decision changes the user-visible outcome: rejection now versus a later cancellation or compensation.

**Anti-pattern / failure mode.** Claiming strong consistency and full availability during partitions. Review signal: no rule for which writes are rejected, delayed, or reconciled when regions lose contact.

**Related.** [PACELC](#35-pacelc-principle), [Eventual Consistency](#36-eventual-consistency), [Strong Consistency](#37-strong-consistency).

## 35. PACELC Principle

**Definition.** PACELC extends the partition choice with normal operation: if there is a partition, choose availability or consistency; else choose lower latency or stronger consistency.

**Rationale.** Synchronous coordination can provide fresher answers even without a failure, but it adds round trips and tail latency. PACELC therefore forces teams to evaluate both incident behavior and the cost paid on every normal request.

**Example.** A product page uses an asynchronous regional replica and returns within 40 ms, but a just-edited description can be stale for two seconds. A checkout inventory check instead waits 120 ms for synchronous quorum agreement because stale stock could authorize an invalid sale. The different latency budgets follow from different correctness needs.

**Anti-pattern / failure mode.** Designing only for partition incidents while paying unnecessary consensus latency on every read. Review signal: no measured staleness allowance or p99 budget distinguishes read classes.

**Related.** [CAP](#34-cap-theorem), [Eventual Consistency](#36-eventual-consistency), [Strong Consistency](#37-strong-consistency).

**How to read the decision view:** the first branch applies only during lost communication; the second addresses normal-request trade-offs. The examples are choices with consequences, not permanent labels for an entire database.

```mermaid
flowchart TD
  Start["Replica or coordinator decision"] --> Partition{"Can the required replicas<br/>communicate now?"}
  Partition -->|No: partition| CP["Reject or delay conflicting work<br/>preserve chosen consistency"]
  Partition -->|No: partition| AP["Accept divergent local work<br/>preserve availability; reconcile later"]
  Partition -->|Yes: normal operation| Need{"Is a stale answer<br/>unsafe for this operation?"}
  Need -->|Yes: inventory or rights| Sync["Coordinate synchronously<br/>pay latency for fresher agreement"]
  Need -->|No: profile or product copy| Async["Serve local or asynchronous replica<br/>meet latency target; expose staleness"]
  CP --> OutcomeCP["Outcome: some users cannot write"]
  AP --> OutcomeAP["Outcome: conflict resolution required"]
  Sync --> OutcomeSync["Outcome: fresher answer, higher p99"]
  Async --> OutcomeAsync["Outcome: faster answer, bounded staleness"]
```

## 36. Eventual Consistency

**Definition.** Replicas converge after updates stop and communication resumes, while allowing temporary divergence before convergence.

**Rationale.** Accepting local writes and asynchronous replication keeps work available and fast, but readers must tolerate a convergence window. The mechanism shifts work from immediate coordination to conflict handling, versioning, and stale-read design.

**Example.** A user changes their display name in region A. Region B serves the old name for two seconds, then applies the same versioned update and converges. If the user must see their own edit immediately, the API routes that user's reads to the writer or returns the accepted local version instead of pretending all replicas are current.

**Anti-pattern / failure mode.** Interpreting “eventual” as instantaneous or using unreconciled replicas for money, permissions, or stock decisions. Review signal: no convergence metric, conflict rule, or read-your-writes path.

**Related.** [Strong Consistency](#37-strong-consistency), [PACELC](#35-pacelc-principle), [Idempotency](#38-idempotency-principle).

## 37. Strong Consistency

**Definition.** Operations behave as if they occur atomically in one globally consistent order, so successful reads observe the required latest state rather than an independently divergent replica.

**Rationale.** Money, inventory, and access rights can make conflicting answers unsafe. Coordination or a single authoritative writer prevents those conflicts, but adds latency and can reject work when the required participants cannot agree.

**Example.** A transfer commits both ledger entries through one authoritative consensus-backed transaction. Only after commitment does the API report success, so a subsequent balance check cannot treat an uncommitted transfer as complete. During loss of quorum, the API returns retryable unavailability rather than two conflicting balances.

**Anti-pattern / failure mode.** Applying the strongest coordination to every profile view and analytics read. Review signal: cross-region synchronous calls on low-risk reads with no correctness requirement that justifies their p99 cost.

**Related.** [CAP](#34-cap-theorem), [Eventual Consistency](#36-eventual-consistency), [Single Writer](#46-single-writer-principle).

## 38. Idempotency Principle

**Definition.** Repeating the same logical operation produces the same business effect as performing it once.

**Rationale.** A timeout leaves the client unsure whether the server committed, so safe retries need a stable identity and stored outcome. Deduplication turns an ambiguous network result into a repeatable application result.

**Example.** A payment client sends key `checkout-847` for a $40 authorization. The first request commits but its response is lost; the retry returns the original authorization instead of charging again. Reusing the key with a different amount is rejected as a key conflict rather than silently charging a different operation.

**Anti-pattern / failure mode.** Generating a new idempotency key on every attempt or deduplicating only in volatile memory. Review signal: duplicate charges after restart, or keys that are not scoped to an actor and operation.

**Related.** [Retry with Backoff](#42-retry-with-backoff), [At-Least-Once Delivery](#43-at-least-once-delivery), [Exactly-Once Processing](#45-exactly-once-processing-semantics).

## 39. Bulkhead Principle

**Definition.** Partition resources so one slow or failing dependency cannot exhaust every worker, connection, queue, or tenant.

**Rationale.** A shared pool couples failure domains: one dependency that stops responding can occupy all workers and starve unrelated calls. Independent pools and queues bound that blast radius.

**Example.** A web service reserves 20 connections for payments and 10 for recommendations, each with a bounded queue. When recommendations stall, only its 10-connection pool fills; payment calls still have capacity, though excess recommendation requests are rejected quickly.

**Anti-pattern / failure mode.** Separate pools with unlimited queues or nested calls that still share one unbounded executor. Review signal: one dependency's latency raises resource usage for every endpoint.

**Related.** [Fault Isolation](#49-fault-isolation-principle-distributed-services), [Circuit Breaker](#40-circuit-breaker-pattern), [Backpressure](#48-backpressure-principle).

## 40. Circuit Breaker Pattern

**Definition.** Stop calling a dependency after sustained failures, then allow limited probes after a cooldown to decide whether recovery has occurred.

**Rationale.** Repeated calls to an unavailable dependency consume local resources and slow its recovery. Failing fast during the open state protects both sides; a half-open probe restores traffic only after evidence of recovery.

**Example.** After 5 qualifying failures within 10 seconds, a breaker opens for 30 seconds and returns an explicit unavailable result. It then permits one probe: success closes the breaker and restores calls, while failure reopens it for another cooldown. Validation errors do not count as dependency-health failures.

**Anti-pattern / failure mode.** Retrying through an open breaker, never probing again, or letting many half-open probes create a new burst. Review signal: fallback behavior is undefined or breaker metrics cannot distinguish open, half-open, and closed decisions.

**How to read this lifecycle:** normal calls begin closed, qualifying failures open the circuit, and only a successful limited probe restores the closed state.

```mermaid
stateDiagram-v2
  state "Closed: calls allowed" as Closed
  state "Open: fail fast during cooldown" as Open
  state "Half-open: limited recovery probe" as HalfOpen
  [*] --> Closed
  Closed --> Open: qualifying failure threshold reached
  Open --> HalfOpen: cooldown expires
  HalfOpen --> Closed: probe succeeds
  HalfOpen --> Open: probe fails; restart cooldown
```

**Related.** [Timeout](#41-timeout-principle), [Retry with Backoff](#42-retry-with-backoff), [Bulkhead](#39-bulkhead-principle).

## 41. Timeout Principle

**Definition.** Bound how long a caller waits for a remote operation, including connection, response, and overall deadline budgets.

**Rationale.** Unbounded waiting ties up workers and propagates latency upstream. A deadline converts a stalled dependency into a controlled outcome and tells retries how much time remains.

**Example.** A request has a 500 ms end-to-end budget. It allows 100 ms to connect and 250 ms for a downstream response, leaving time to return a marked-stale cache entry before the caller's deadline. A single fixed two-second timeout would not fit this request's budget.

**Anti-pattern / failure mode.** Infinite client defaults, a downstream timeout longer than the caller's deadline, or retries whose combined waits exceed the budget. Review signal: threads remain blocked after the user-facing request has already timed out.

**Related.** [Circuit Breaker](#40-circuit-breaker-pattern), [Retry with Backoff](#42-retry-with-backoff), [Bulkhead](#39-bulkhead-principle).

## 42. Retry with Backoff

**Definition.** Retry only transient failures, with increasing randomized delays, a bounded attempt count, and an overall deadline.

**Rationale.** Immediate synchronized retries can overload a recovering dependency. Backoff gives it time, jitter spreads attempts, and idempotency ensures that repeating an ambiguous request does not repeat its business effect.

**Example.** With a stable key `charge-91`, attempt 1 times out after 200 ms, attempt 2 receives a transient 503 after a 100 ms-plus-jitter delay, and attempt 3 succeeds after a 200 ms-plus-jitter delay. All attempts reuse the key and fit within the caller deadline; a 422 validation response stops immediately with no retry.

**Anti-pattern / failure mode.** Retrying permanent errors, changing idempotency keys, nesting independent retry loops, or omitting jitter. Review signal: attempt multiplication and synchronized load spikes during recovery.

**Related.** [Timeout](#41-timeout-principle), [Idempotency](#38-idempotency-principle), [Circuit Breaker](#40-circuit-breaker-pattern).

## 43. At-Least-Once Delivery

**Definition.** Messages may be delivered one or more times, so duplicates are normal and consumers must make repeated processing safe.

**Rationale.** Acknowledgment loss and redelivery preserve liveness when exactly-once transport is unavailable, but they move duplicate handling into the consumer's state and side-effect boundaries.

**Example.** A queue redelivers message `m-18` after a consumer commits its ledger entry but before the broker receives the acknowledgment. The second attempt finds `m-18` in the transactional inbox and acknowledges without posting another entry.

**Anti-pattern / failure mode.** Acknowledging before committing, or assuming a broker feature alone removes duplicate business effects. Review signal: duplicate rows or external calls after consumer restarts.

**Related.** [Idempotency](#38-idempotency-principle), [At-Most-Once Delivery](#44-at-most-once-delivery), [Exactly-Once Processing](#45-exactly-once-processing-semantics).

## 44. At-Most-Once Delivery

**Definition.** Messages are delivered zero or one time: duplicates are avoided by acknowledging or dropping before processing guarantees are established, but loss is possible.

**Rationale.** Fire-and-forget delivery reduces coordination and deduplication work for data whose loss is acceptable. It is a deliberate reliability trade-off, not a cheaper substitute for durable delivery.

**Example.** A best-effort metrics agent emits a latency sample without waiting for acknowledgment. A process crash can lose that sample, while dashboards remain correct about received samples; order or payment events would instead require durable retry and idempotent consumption.

**Anti-pattern / failure mode.** Using fire-and-forget for critical records. Review signal: monitoring cannot distinguish missing data from inactivity, and no loss budget justifies the gap.

**Related.** [At-Least-Once Delivery](#43-at-least-once-delivery), [Exactly-Once Processing](#45-exactly-once-processing-semantics).

## 45. Exactly-Once Processing Semantics

**Definition.** Apply each logical effect once within a stated boundary, usually through transactional deduplication and idempotent outputs rather than once-only network delivery.

**Rationale.** Retries can repeat delivery, but a consumer transaction can atomically record the event ID, apply state changes, and checkpoint progress. Outside that boundary, external side effects still need their own idempotency or reconciliation.

**Example.** A payment consumer processes `evt-7` by inserting a unique inbox record and ledger entry in one database transaction. A replay finds the existing record and produces no new entry. An email sent outside that transaction still requires a provider idempotency key because the database cannot roll it back.

**Anti-pattern / failure mode.** Advertising “exactly once” without naming the boundary. Review signal: deduplication and side effects commit separately, or third-party calls have no duplicate-protection mechanism.

**Related.** [Idempotency](#38-idempotency-principle), [At-Least-Once Delivery](#43-at-least-once-delivery).

## 46. Single Writer Principle

**Definition.** Assign one authoritative writer for a given aggregate, key, or partition so conflicting writes have a clear serialization point.

**Rationale.** Concurrent independent writers require locks, consensus, or conflict merging. Routing writes for the same state through one owner simplifies ordering and makes authority observable.

**Example.** Every command for order `O-9` routes to the order owner, which validates and appends sequence `18` before `19`. Reporting services consume events or read replicas but never update the order row directly, so their writes cannot overwrite the authoritative sequence.

**Anti-pattern / failure mode.** Multiple services update the same row with last-write-wins behavior. Review signal: lost updates, lock contention, or no service that can state the authoritative write sequence.

**Related.** [Strong Consistency](#37-strong-consistency), [Leader Election](#47-leader-election-principle).

## 47. Leader Election Principle

**Definition.** Use consensus or an equivalent coordination mechanism to choose one coordinator for a bounded responsibility, with failover and fencing against stale leaders.

**Rationale.** Scheduled jobs and partition assignment often need one active coordinator. Election replaces manual failover, but a paused former leader can still believe it owns the role unless every action carries a checked generation or fencing token.

**Example.** Node B wins term `12` for nightly reconciliation and includes that fencing token when writing. After node A recovers from a pause with term `11`, the storage layer rejects its writes, preventing two leaders from running the same batch.

**Anti-pattern / failure mode.** A hard-coded primary, or leader election without fencing. Review signal: split-brain job runs or stale leaders can still write after losing leadership.

**Related.** [Single Writer](#46-single-writer-principle), [Fault Isolation](#49-fault-isolation-principle-distributed-services).

## 48. Backpressure Principle

**Definition.** Propagate capacity limits upstream so producers slow, reject, or shed work before buffers and latency grow without bound.

**Rationale.** A consumer cannot become faster merely by queuing more input. Bounded queues and explicit capacity signals protect memory and make overload visible at the producer decision point.

**Example.** A stream worker has a 1,000-item bounded buffer. At 80% occupancy it requests a lower producer rate; at full capacity the producer returns a retryable overload response instead of allocating another unbounded queue. Latency and dropped-work metrics expose the degradation.

**Anti-pattern / failure mode.** Unbounded in-memory queues or accepting every request until out-of-memory termination. Review signal: queue age and memory rise together with no upstream rejection or rate signal.

**Related.** [Bounded Resource](performance.md#58-bounded-resource-principle), [Graceful Degradation](#50-graceful-degradation), [Bulkhead](#39-bulkhead-principle).

## 49. Fault Isolation Principle (Distributed Services)

> Distributed-services scope — for process supervision see [Fault Isolation (BEAM supervision)](beam-otp.md#102-fault-isolation-beamotp-supervision).

**Definition.** Contain failures within explicit service, resource, and data boundaries so one component's fault does not cascade through the whole system.

**Rationale.** Shared failure domains let a small outage become a total outage. Timeouts, bulkheads, independent data ownership, and degraded paths limit propagation and preserve useful functionality.

**Example.** When recommendations exceed their connection-pool budget, only that endpoint sheds load; the product page omits recommendations and continues serving product details. Payment and order writes use separate pools and are not blocked by the recommendation outage.

**Anti-pattern / failure mode.** Shared executors, credentials, schemas, and crash domains reconnect supposedly isolated services. Review signal: a minor dependency outage produces full-site failure.

**Related.** [Bulkhead](#39-bulkhead-principle), [Graceful Degradation](#50-graceful-degradation), [Fault Isolation (BEAM)](beam-otp.md#102-fault-isolation-beamotp-supervision).

## 50. Graceful Degradation

**Definition.** Preserve explicitly selected partial functionality when a dependency fails, with visible quality or freshness limits.

**Rationale.** Not every feature has equal criticality. Defining fallback behavior in advance keeps the core user task available while preventing a minor outage from becoming a total failure.

**Example.** If search is unavailable, the catalog serves a cached category page marked “results updated five minutes ago” and still allows viewing product details. It does not silently claim the cached inventory is current; checkout follows its separate authoritative availability path.

**Anti-pattern / failure mode.** All-or-nothing endpoints, or fallbacks that hide stale or unauthorized data. Review signal: users cannot tell which functionality is degraded or operators cannot measure fallback activation.

**Related.** [Fault Isolation](#49-fault-isolation-principle-distributed-services), [Circuit Breaker](#40-circuit-breaker-pattern), [Backpressure](#48-backpressure-principle).

## 51. Event Sourcing Principle

> Canonical treatment: [CQRS & Event Sourcing](../architecture/system/cqrs-event-sourcing.md). This entry summarizes the principle; the canonical page covers log design, projections, and operational trade-offs.

**Definition.** Store authoritative state changes as an append-only event sequence and derive current state by replaying that sequence.

**Rationale.** The log preserves how state evolved, enabling audit and new projections. It replaces a single current-row snapshot with schema evolution, ordering, replay, and projection-management responsibilities.

**Example.** Starting from `100`, events `Deposit(25)` and `Withdraw(40)` replay to balance `85`. A new reporting projection can rebuild that result from the same ordered events without rerunning the original deposit or withdrawal commands.

**Anti-pattern / failure mode.** Appending events without stable schemas or replay ownership, then being unable to explain or rebuild state. Review signal: projections disagree and no sequence or rebuild procedure identifies the correct history.

**Related.** [CQRS](#52-cqrs-command-query-responsibility-segregation), [Single Source of Truth](development.md#90-single-source-of-truth-ssot), canonical [CQRS & Event Sourcing](../architecture/system/cqrs-event-sourcing.md).

## 52. CQRS (Command Query Responsibility Segregation)

> Canonical treatment: [CQRS & Event Sourcing](../architecture/system/cqrs-event-sourcing.md). This entry summarizes read/write separation and when Event Sourcing is relevant.

**Definition.** Separate the model that validates and commits writes from models optimized for queries, with explicit synchronization and freshness semantics.

**Rationale.** Complex write invariants and high-volume read shapes can conflict. Separate models let each optimize for its job, but introduce projection lag and another consistency boundary that simple CRUD may not justify.

**Example.** A command updates authoritative order state and emits version `42`; a denormalized order-history projection later applies version `42` and reports its processed version to readers. A user can therefore distinguish an accepted write from a read view that is still at version `41`.

**Anti-pattern / failure mode.** Creating dual models for basic CRUD without a scaling or query need. Review signal: extra projections and lag handling exist but no measured workload requires them.

**Related.** [Event Sourcing](#51-event-sourcing-principle), [Separation of Concerns](general-design.md#9-separation-of-concerns-soc), canonical [CQRS & Event Sourcing](../architecture/system/cqrs-event-sourcing.md).
