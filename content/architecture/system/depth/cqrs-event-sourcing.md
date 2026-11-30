# CQRS + Event Sourcing — Depth

> Main page: [cqrs-event-sourcing](../cqrs-event-sourcing.md).

## Basic Recap

CQRS separates command handling from query models, and event sourcing stores each accepted state change as an immutable event. The write model enforces invariants and appends events; projectors derive disposable read views from the log. Replays support audits, historical reconstruction, and new queries without changing the original decisions. This power brings eventual consistency, schema evolution, and projection operations.

## Complex Scenario

A bank disputes service must explain every status transition while serving both agent timelines and high-volume customer summaries. Commands append events with an expected aggregate version, and separate projectors maintain a summary database and a search index. A new regulatory view should be buildable from the same history. Customer screens may read a projection, but dispute decisions always go through the write model.

```mermaid
flowchart LR
  Agents["Dispute agents"] --> Commands["Command API and write model"]
  Commands --> Version{"Expected version matches?"}
  Version -->|yes| Log[("Immutable dispute event log")]
  Log --> SummaryProjector["Summary projector"]
  Log --> SearchProjector["Search projector"]
  Log --> RegulationProjector["Regulatory projector"]
  SummaryProjector --> SummaryDB[("Customer summary DB")]
  SearchProjector --> Search[("Case search index")]
  RegulationProjector --> AuditView[("Regulatory timeline view")]
  Customers["Customer queries"] --> SummaryDB
  Agents --> Search
```

**Failure walkthrough.** The summary projector crashes on an unknown legacy event while commands continue appending. Customer balances remain stale, retries of the same event block its partition, and a traffic spike makes the lag visible as contradictory agent and customer screens. Mitigate with additive event upcasting, idempotent projector checkpoints, quarantine plus an alerted replay procedure, and read responses that expose projection freshness; rebuild the fixed projection into a new store before switching queries atomically.

**Edge cases** — concurrent commands use optimistic version checks, command retries need deterministic idempotency, and event ordering is guaranteed per aggregate rather than across every dispute. Memory pressure during replay requires batched checkpoints instead of loading the full log into one process.

**Sketch** (illustrative pseudocode, not runnable):

```text
command AcceptEvidence:
  key: dispute_id + command_id
  precondition: aggregate_version == expected_version
  on_success: append EvidenceAccepted{event_version: 3, ...}
  on_version_conflict: reload_and_reject_or_revalidate

projector customer-summary:
  batch_size: 500
  checkpoint: transactional_with_projection_rows
  on legacy EvidenceAccepted.v1:
    upcast_to_v3(defaults_from_original_payload)
  on unrecognized_event:
    stop_partition_and_alert

read customer-summary:
  return {summary, projected_through, freshness}
  never_claim: authoritative_current_write_state
```

## Failure Modes / Trade-offs

- **Event log as mutable database:** teams patch history to fix projections, destroying the audit guarantee. Corrections should be new facts with a clear relationship to earlier events.
- **Leaky event schema:** serialized class internals become permanent public history, making refactoring hazardous. Use explicit business schemas and tested upcasters.
- **Read-your-write surprise:** a command returns success but an immediate query shows the old view. Return the new version, use a command result view, or apply bounded consistency waiting only where required.
- **Complexity trade-off:** independent read shapes and complete history are valuable, but every feature now touches commands, events, upcasters, projections, and replay tooling.

**History review.** Event payloads should record business facts and decision context, not secrets copied from request bodies; immutability makes careless sensitive data especially durable.

**Projection review.** Track lag per projection and partition, test rebuilds routinely, and keep projector code versioned alongside the read schema it produces.

**Command review.** Validate invariants against the aggregate's replayed state and reject stale expected versions explicitly rather than overwriting another agent's decision.

- **Privacy trade-off:** deletion requests may require crypto-shredding or separate personally identifiable data because rewriting an immutable history is not an acceptable erasure strategy.
- **Storage trade-off:** snapshots can shorten replay but add another versioned artifact and never replace the events needed for a new projection.
- **Operations trade-off:** read stores are disposable in theory only when replay capacity, backfill traffic, cutover, and correctness checks have been rehearsed.

### Constraint-based use / avoid

| Constraint | Recommendation |
|---|---|
| Compliance requires attributable, reconstructable decision history | **Use** immutable events with access controls, schema governance, and tested retention rules. |
| Reads and writes have sharply different scale and query shapes | **Use** tailored projections and scale them separately from command validation. |
| Users require immediate globally consistent reads after every write | **Avoid** asynchronous projections on that path, or provide a synchronous read-your-write mechanism. |
| Small team with ordinary CRUD and no audit or replay requirement | **Avoid** event sourcing; current-state persistence is much cheaper to operate. |
| Storage budget cannot retain indefinite history | **Use cautiously:** define lawful archival and snapshot policies without silently deleting required audit facts. |