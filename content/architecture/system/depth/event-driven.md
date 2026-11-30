# Event-Driven Architecture — Depth

> Main page: [event-driven](../event-driven.md).

## Basic Recap

Event-driven architecture publishes durable facts that other components can consume asynchronously. Producers do not need to know every reaction, and consumers can scale or recover at their own pace. A broker buffers delivery, but domain truth remains with the producing application unless a stronger log-based model is chosen. The approach exchanges immediate consistency and simple call traces for loose coupling and elasticity.

## Complex Scenario

A ticketing platform emits `OrderConfirmed` after a database commit, triggering seat delivery, loyalty points, fraud scoring, and analytics. A new consumer should be addable without changing checkout. Each consumer keeps its own checkpoint and store, and event versions include an order identifier and occurrence time. Checkout uses an outbox so a successful order cannot silently lose its event.

```mermaid
flowchart LR
  Checkout["Checkout producer"] --> Tx["Order transaction and outbox"]
  Tx --> OrderDB[("Orders DB")]
  Relay["Outbox relay"] --> Broker[("Partitioned event broker")]
  Tx --> Relay
  Broker --> Delivery["Seat delivery consumer"]
  Broker --> Loyalty["Loyalty consumer"]
  Broker --> Fraud["Fraud consumer"]
  Broker --> Analytics["Analytics consumer"]
  Delivery --> Mail["Email provider"]
  Delivery --> DLQ[("Delivery dead-letter topic")]
  Loyalty --> PointsDB[("Points DB")]
  Analytics --> Warehouse[("Analytics store")]
```

**Failure walkthrough.** During a tenfold sales burst, the email provider goes down and delivery retries repeatedly at the head of each partition. Lag grows, duplicates reach loyalty after redeployments, and checkout would fail if it published synchronously to a congested broker. Mitigate with outbox-based producer decoupling, consumer idempotency records, bounded retries with backoff, a dead-letter path plus replay tooling, and consumer scaling by lag without exceeding downstream provider limits.

**Edge cases** — concurrency needs per-order aggregate versions, retries assume at-least-once delivery, and ordering is normally preserved only within a partition key. Partial failure requires committing the consumer state and checkpoint atomically where possible, or making replay harmless.

**Sketch** (illustrative pseudocode, not runnable):

```text
event OrderConfirmed.v2:
  key: order_id
  fields: {event_id, order_id, occurred_at, seats[], total}
  compatibility: additive_fields_only

consumer seat-delivery:
  group: delivery-production
  on event:
    if inbox.contains(event_id): acknowledge
    else: send_and_record_inbox(event)
  retry: exponential_backoff(max=5)
  on_exhausted: dead_letter_with_cause

operations:
  scale_signal: consumer_lag
  alert: oldest_lag > 90s or dead_letter_growth
```

## Failure Modes / Trade-offs

- **Event soup:** vague events such as `ObjectUpdated` carry no stable business meaning, forcing consumers to inspect mutable producer state.
- **Distributed schema coupling:** a producer renames a field and breaks unknown consumers. Registry checks and consumer-driven contract tests should gate publication.
- **Poison-message blockage:** endless retries prevent later valid events from progressing. Dead-lettering is useful only when ownership, alerting, and replay procedures exist.
- **Consistency trade-off:** producers stay responsive during bursts and consumers evolve independently, but users and operators must handle stale views and delayed reactions.

**Flow review.** Document which business fact each topic carries, its partition key, retention, owner, and known consumers; a topic named after a technical layer is usually a weak contract.

**Replay review.** Reprocessing history must not resend customer email or award points twice, so side-effect consumers need separate replay modes or durable idempotency evidence.

**Lag review.** Monitor the oldest unconsumed timestamp as well as message count, since many tiny events can hide a badly delayed consumer.

- **Broker trade-off:** managed brokers reduce infrastructure work but still require schema, quota, residency, recovery, and cost decisions.
- **Coupling trade-off:** producers avoid direct consumer dependencies, yet consumers become semantically dependent on event meaning and completeness.
- **Debugging trade-off:** correlation IDs connect a workflow across topics, but they do not replace checkpoints, dead-letter context, and a timeline of consumer decisions.

### Constraint-based use / avoid

| Constraint | Recommendation |
|---|---|
| Bursty traffic with work that can complete later | **Use** broker buffering and scale consumers against measured lag. |
| Many independent reactions to one business fact | **Use** versioned events to avoid changing the producer for each consumer. |
| User must receive an authoritative decision within 100 ms | **Avoid** making asynchronous reactions part of that decision path. |
| Tiny team without broker and replay operating experience | **Avoid** a broad event backbone; start with a managed queue for one clear workflow. |
| Compliance requires an immutable audit trail | **Use cautiously:** delivery events alone are insufficient unless retention, integrity, and access controls are guaranteed. |