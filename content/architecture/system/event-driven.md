# Event-Driven

## Intent

Let services react to published facts instead of calling one another directly, so producers and consumers stay decoupled in both time and knowledge. The producer records what happened; a broker delivers that fact; each consumer decides how to react and checkpoints its own progress.

## When It Helps

- One action fans out to several independent reactions: an order confirmation can trigger billing, notifications, fraud scoring, and analytics.
- Producers should finish their own transaction without waiting for every reaction or knowing which consumers exist.
- Traffic is spiky and consumers need to drain buffered work at a pace their downstream dependencies can sustain.
- A slow or temporarily unavailable reaction may complete later without making the original business decision unavailable.

## Structure

**How to read this topology:** arrows leaving the broker are independent subscriptions, not synchronous calls from Checkout. Each consumer writes only to its own store, and the broker carries delivery state rather than owning business records.

```mermaid
flowchart LR
  Checkout["Checkout<br/>producer"] -->|publishes fact<br/>order.placed| Broker[("Event broker")]
  Broker -->|billing subscription| Billing["Billing<br/>consumer"]
  Broker -->|notifications subscription| Notifications["Notifications<br/>consumer"]
  Broker -->|analytics subscription| Analytics["Analytics<br/>consumer"]
  Billing -->|owns billing writes| BillingDB[("Billing DB")]
  Notifications -->|owns delivery records| NotificationDB[("Notifications store")]
  Analytics -->|owns analytical writes| AnalyticsDB[("Analytics store")]
```

- **Deployment unit:** producers, consumers, and the broker deploy and scale independently. Adding a consumer does not require a producer release.
- **Communication:** asynchronous queue or stream delivery replaces direct producer-to-consumer calls. A producer can commit before consumers process the event.
- **Data ownership:** each consumer owns its store and subscription checkpoint. The broker retains and delivers events but is not automatically the domain's source of truth.

## Rules

1. Producers publish facts about what happened, never commands addressed to a particular hidden consumer.
2. Consumers own their subscription position and must handle duplicate and out-of-order delivery; at-least-once transport makes idempotent effects necessary.
3. Event schemas evolve backward-compatibly. Breaking changes ship as new versions or topics rather than silently reinterpreting existing events.
4. The broker is infrastructure: business rules stay in producers and consumers, not in opaque routing configuration.
5. A consumer commits its state changes and checkpoint atomically where possible, or records enough idempotency evidence to make replay harmless.

## Illustrative Snippet

> Illustrative pseudocode — not runnable.

```text
topic: order.placed
version: v2
fields: {event_id, order_id, occurred_at, total, items[]}

producer checkout:
  after local commit:
    publish(order.placed, key = order_id)

consumer billing:
  on order.placed:
    apply_once(event_id):
      charge(total)

consumer notifications:
  on order.placed:
    send_with_idempotency_key(event_id, items)
```

## Basic Recap

Event-driven architecture trades a direct call chain for a durable fact and independent reactions. The producer keeps ownership of the original business decision, the broker buffers delivery, and consumers own their projections, side effects, and checkpoints. This improves temporal decoupling and burst absorption, but the system must now make duplicate delivery, stale views, schema evolution, replay, and operational lag explicit instead of hiding them behind a method return.

## Complex Scenario

A ticketing platform emits `OrderConfirmed` after a database commit, triggering seat delivery, loyalty points, fraud scoring, and analytics. A new consumer must be addable without changing checkout. Checkout uses an outbox so a committed order cannot silently lose its event, and every event carries a stable `event_id`, `order_id`, occurrence time, and schema version.

### Topology and ownership

**How to read this topology:** Checkout's order and outbox records commit together. The relay publishes but does not invent order facts. Consumers own separate stores and recovery paths; only seat delivery uses the email provider and delivery dead-letter topic.

```mermaid
flowchart LR
  Checkout["Checkout producer"] -->|commits order + pending event<br/>in one local transaction| OrderDB[("Orders DB")]
  OrderDB -->|contains unpublished events| Outbox[("Outbox records")]
  Relay["Outbox relay"] -->|polls and retries unpublished records| Outbox
  Relay -->|publishes with partition key order_id| Broker[("Partitioned event broker")]
  Broker -->|seat-delivery subscription| Delivery["Seat delivery consumer"]
  Broker -->|loyalty subscription| Loyalty["Loyalty consumer"]
  Broker -->|fraud subscription| Fraud["Fraud consumer"]
  Broker -->|analytics subscription| Analytics["Analytics consumer"]
  Delivery -->|sends with event_id idempotency key| Mail["Email provider"]
  Delivery -->|records poison event after bounded retries| DLQ[("Delivery dead-letter topic")]
  Loyalty -->|inbox + points + checkpoint| PointsDB[("Points DB")]
  Fraud -->|owns scores and checkpoint| FraudDB[("Fraud DB")]
  Analytics -->|owns append-only feed| Warehouse[("Analytics store")]
```

### Timed duplicate and provider-failure walkthrough

Start with committed order `O-17` and event `evt-42` during a tenfold sales burst. The email provider is unavailable, and the loyalty consumer later redeploys after processing the event but before its acknowledgment is recorded.

**How to read this sequence:** labels `1` through `7` correspond to the walkthrough below. Loyalty and seat delivery process the same published event independently; the email timeout is ambiguous, so retries reuse `evt-42` as the provider idempotency key.

```mermaid
sequenceDiagram
  participant C as Checkout
  participant D as Orders DB + Outbox
  participant R as Outbox Relay
  participant B as Event Broker
  participant L as Loyalty Consumer
  participant E as Seat Delivery
  participant M as Email Provider
  participant Q as Delivery DLQ

  C->>D: 1. Commit O-17 + evt-42 atomically
  R->>D: Read unpublished evt-42
  R->>B: 2. Publish evt-42 with key O-17
  B-->>R: Acknowledge publication
  R->>D: 3. Mark evt-42 published
  B->>L: Deliver evt-42
  L->>L: 4. Commit inbox(evt-42) + points + checkpoint
  B->>E: Deliver evt-42
  E->>M: 5. Send ticket with idempotency key evt-42
  M--xE: Timeout — send outcome is ambiguous
  loop Bounded backoff, at most 5 attempts
    E->>M: Retry same evt-42 and idempotency key
    M--xE: Provider unavailable
  end
  E->>Q: 6. Record evt-42 + cause + retry history
  E->>B: Advance checkpoint after durable DLQ record
  Note over L: Redeployment causes redelivery
  B->>L: Redeliver evt-42
  L->>L: 7. Inbox already contains evt-42 — add no points
  L-->>B: Acknowledge duplicate
```

1. **Commit the fact locally.** Checkout commits `O-17` and its outbox event in one transaction, so it can answer the customer without waiting for email, loyalty, fraud, or analytics.
2. **Publish independently.** The relay publishes `evt-42` with partition key `O-17`; per-key ordering avoids assuming a global order across all orders.
3. **Retry publication safely.** The relay marks the outbox row only after broker acknowledgment. A relay crash can therefore republish, which consumers must tolerate.
4. **Make loyalty idempotent.** One loyalty transaction inserts the inbox ID, adds points, and advances the checkpoint. If any part fails, the whole effect rolls back for retry.
5. **Treat the email timeout as ambiguous.** The provider may have accepted the send before timing out. Reusing the provider idempotency key prevents a second effect when the provider supports deduplication.
6. **Unblock the partition deliberately.** After bounded retries, seat delivery durably records the event and failure context in the DLQ before advancing. Operators alert on DLQ growth and oldest consumer lag; if the provider cannot deduplicate, they reconcile send status before replay.
7. **Discard duplicate effects, not delivery.** Loyalty receives `evt-42` again after redeployment, finds the inbox record, adds no more points, and acknowledges the duplicate.

**Worked outcome:** checkout remains available during the burst; loyalty awards points once despite redelivery; seat delivery stops blocking later events after five failed attempts; and operators can replay from the DLQ with the original event ID and an explicit provider-reconciliation rule. The trade-off is delayed ticket delivery and more operational state, not a claim of exactly-once network delivery.

**Edge cases:** concurrency needs per-order aggregate versions; retries assume at-least-once delivery; ordering is normally preserved only within a partition key. Consumer state and checkpoint should commit atomically where possible. Provider calls that cannot be transactional need stable idempotency keys or a reconciliation step before replay.

**Sketch** (illustrative pseudocode, not runnable):

```text
event OrderConfirmed.v2:
  key: order_id
  fields: {event_id, order_id, occurred_at, seats[], total}
  compatibility: additive_fields_only

consumer loyalty:
  on event:
    transaction:
      return acknowledge if inbox.contains(consumer = "loyalty", event.event_id)
      inbox.insert(unique(consumer, event.event_id))
      points.apply(event.order_id, event.total)
      checkpoint.advance(event.position)

consumer seat-delivery:
  group: delivery-production
  on event:
    provider.send(event.seats, idempotency_key = event.event_id)
  retry: exponential_backoff_with_jitter(max = 5)
  on_exhausted:
    transaction:
      dead_letter.record(event, cause, attempts)
      checkpoint.advance(event.position)

operations:
  scale_signal: consumer_lag and downstream provider capacity
  alert: oldest_lag > 90s or dead_letter_growth
```

## Trade-offs

- **Benefit — loose coupling:** add consumers without touching producers, and let each reaction evolve against a versioned business fact.
- **Benefit — burst resilience:** the broker buffers spikes so producers stay responsive while consumers scale against measured lag and downstream capacity.
- **Cost — eventual consistency:** users and operators must handle stale views and delayed reactions that a synchronous call chain would have made immediate.
- **Cost — operational surface:** schema governance, partition sizing, retention, idempotency, dead letters, replay, and tracing become permanent responsibilities.
- **Cost — semantic coupling:** producers no longer depend on consumer APIs, but consumers still depend on event meaning, completeness, and compatibility.

## When to Use / When Not to Use

Use when:
- Several independent reactions may complete later, and a broker's buffering and replay semantics solve a measured scaling or decoupling need.
- The team can operate schema versions, idempotent consumers, lag alerts, dead-letter ownership, and replay procedures.

Avoid when:
- The user needs an authoritative decision within a strict latency budget; keep that decision on a synchronous transactional path and publish only subsequent facts.
- A direct call or simple job queue already satisfies the workflow with less operational overhead.
- The team cannot define event ownership, retention, duplicate handling, and recovery; adding more topics will amplify ambiguity rather than remove coupling.

## Anti-pattern / Failure Mode

- **Misuse:** assuming broker delivery guarantees exactly-once business effects without idempotent consumers.
- **Review signal:** consumers depend on global event order, acknowledge before committing side effects, or retry side effects without stable idempotency keys.

## Failure Modes / Trade-offs

- **Event soup:** vague events such as `ObjectUpdated` lack stable business meaning and force consumers to inspect mutable producer state. Name the business fact and minimum complete contract instead.
- **Distributed schema coupling:** a producer renames a field and breaks unknown consumers. Registry checks and consumer-driven contract tests should gate publication.
- **Poison-message blockage:** endless retries prevent later valid events from progressing. Dead-lettering works only with ownership, alerting, cause capture, and replay procedures.
- **Unsafe replay:** reprocessing history can resend email or award points twice. Side-effect consumers need durable idempotency evidence, a separate replay mode, or explicit reconciliation.
- **Misleading lag metrics:** many tiny events can hide a badly delayed consumer. Monitor the oldest unconsumed timestamp and DLQ growth as well as message count.
- **False broker simplicity:** managed brokers reduce infrastructure work but leave schema, quota, residency, recovery, and cost decisions with the team.
- **Debugging gaps:** correlation IDs connect a workflow across topics, but they do not replace checkpoints, dead-letter context, and a timeline of consumer decisions.

### Constraint-based use / avoid

| Constraint | Recommendation |
|---|---|
| Bursty traffic with work that can complete later | **Use** broker buffering and scale consumers against measured lag and downstream capacity. |
| Many independent reactions to one business fact | **Use** versioned events to avoid changing the producer for each consumer. |
| User must receive an authoritative decision within 100 ms | **Avoid** making asynchronous reactions part of that decision path; use a synchronous transaction and publish the resulting fact. |
| Tiny team without broker and replay operating experience | **Avoid** a broad event backbone; start with a managed queue for one clear workflow. |
| Compliance requires an immutable audit trail | **Use cautiously:** delivery events alone are insufficient unless retention, integrity, and access controls are guaranteed; consider the canonical event-sourcing treatment. |

## Related Patterns

- [Microservices](microservices.md) — services frequently use events for temporal decoupling, while service and data ownership remain separate decisions.
- [CQRS + Event Sourcing](cqrs-event-sourcing.md) — centers on an authoritative event log and separate read/write models, not merely broker-delivered reactions.
- [Serverless](serverless.md) — functions pair naturally with event triggers, but still need idempotency, concurrency limits, and replay handling.
- [Observer](../../patterns/behavioral/observer.md) — an in-process notification precursor without broker durability or independent consumer checkpoints.
- [Idempotency](../../principles/distributed-systems.md#38-idempotency-principle) — makes retries and redelivery safe at the business-effect boundary.
