# Observer

## Intent

Let a subject announce committed changes to any number of registered observers through a common contract, without depending on their concrete channel or reaction logic.

## Motivation

An online order changes from `paid` to `shipped`, and both Email and SMS must react. If `Order` calls each channel directly, adding Push means editing and retesting order-status code, and an SMS outage can prevent the email attempt. Observer moves channel membership into registration and gives each reaction the same notification boundary. The order publishes one status fact; subscribed channels react independently, so adding Push changes wiring rather than the subject's status workflow.

## Structure

**How to read this diagram:** registration flows from concrete observers into the subject's subscription collection, while notification flows back through the observer contract after a committed change. The subject stores contract references, not Email- or SMS-specific behavior.

```mermaid
flowchart LR
  Email["Email<br/>concrete observer"] -->|registers or unsubscribes| Order["Order<br/>subject"]
  SMS["SMS<br/>concrete observer"] -->|registers or unsubscribes| Order
  Email -->|implements| Contract["StatusObserver<br/>observer contract"]
  SMS -->|implements| Contract
  Order -->|stores registrations| Contract
  Order -->|notifies after status commit| Contract
```

- **Subject (`Order`)** — owns the status transition and subscriber registry, then publishes an immutable change fact through the contract.
- **Observer contract (`StatusObserver`)** — defines the event input and result or acknowledgement semantics shared by every subscriber.
- **Concrete observers (`Email`, `SMS`)** — register interest, consume notifications, and own channel-specific delivery, retries, and failures.
- **Registration owner** — in this introductory structure the subject holds the registry; a larger event bus can move that responsibility out without changing the one-to-many notification concept.

## Consequences

- **Benefit:** subscribers can attach, detach, and evolve without changing the subject's core transition, which localizes channel additions to registration and observer code.
- **Cost:** notification order, reentrancy, delivery guarantees, and backpressure are no longer visible in a simple method call; they must be documented and measured.
- **Boundary condition:** Observer supplies fan-out, not exactly-once delivery, global ordering, transactionality, or failure isolation. Synchronous calls need per-observer error containment, while durable fan-out needs independent queues, checkpoints, and retry policies.

## Basic Recap

Observer has two distinct phases: **registration establishes who is interested**, and **notification delivers a later fact to those registrations**. The subject owns the fact, not the observers' business processes. A slow or failing consumer should have an explicit isolation boundary rather than implicitly determining every other consumer's latency. Choose Mediator when a central hub must coordinate many-to-many routing decisions rather than merely broadcast one subject's changes.

## Complex Scenario

A warehouse telemetry subject publishes equipment temperature changes to an alerting observer, a search indexer, and a maintenance predictor. New analytical consumers can subscribe without modifying sensor ingestion. A local event bus dispatches durable event envelopes containing equipment identity, per-equipment sequence, and event identifier. Alert delivery remains isolated from indexing cost so a slow analytical observer cannot block ingestion of every reading.

**Scenario handoff:** `Order` corresponds to `TelemetryIngest`, the subject's status commit becomes an event-store append, and the subscriber registry moves to `SubscriptionRegistry`. `Email` and `SMS` correspond to `AlertObserver`, `IndexObserver`, and `MaintenancePredictor`. The constraint that changes is delivery: durable at-least-once subscriptions replace a simple in-process broadcast, so event IDs, checkpoints, bounded queues, and dead letters become part of the contract.

### Worked registration and isolated-notification trace

An operator first registers Alert and Indexer. A sensor then submits `reading(pump-7, temp=82)` with next per-equipment sequence `41`; the committed envelope is `EventEnvelope(id=evt-pump-7-41, seq=41)`.

**How to read this diagram:** the registration phase creates two independent subscriptions before any reading arrives. During notification, calls are drawn in sequence for readability but each subscription owns its queue and checkpoint, so the Indexer failure does not revoke the Alert acknowledgement or the committed reading.

```mermaid
sequenceDiagram
  autonumber
  participant Operator
  participant Registry as SubscriptionRegistry
  participant Sensor
  participant Ingest as TelemetryIngest<br/>subject
  participant Store as EventStore
  participant Bus as TelemetryBus
  participant AlertSub as AlertSubscription
  participant Alert as AlertObserver
  participant IndexSub as IndexSubscription
  participant Indexer as IndexObserver

  Note over Operator,Registry: Registration phase
  Operator->>Registry: subscribe(AlertSubscription)
  Operator->>Registry: subscribe(IndexSubscription)
  Registry-->>Operator: two independent subscriptions
  Note over Sensor,Bus: Notification phase after commit
  Sensor->>Ingest: reading(pump-7, temp=82, nextSeq=41)
  Ingest->>Store: appendCommittedFact(reading)
  Store-->>Ingest: EventEnvelope(evt-pump-7-41, seq=41)
  Ingest->>Bus: publishDurably(event)
  Ingest-->>Sensor: committed reading accepted
  Bus->>AlertSub: enqueue(event)
  AlertSub->>Alert: handle(event)
  Alert-->>AlertSub: acknowledged
  AlertSub-->>Bus: checkpoint(pump-7, 41)
  Bus->>IndexSub: enqueue(event)
  IndexSub->>Indexer: handle(event)
  alt Indexer fails
    Indexer--xIndexSub: indexing error
    IndexSub-->>Bus: retry or deadLetter(event) for Indexer only
  else Indexer succeeds
    Indexer-->>IndexSub: acknowledged
    IndexSub-->>Bus: checkpoint(pump-7, 41)
  end
```

1. Registration creates Alert and Indexer subscriptions with separate queues and checkpoints. No telemetry event exists yet, which keeps subscription management distinct from publication.
2. Ingestion appends the temperature fact before publishing it. Observers receive the stable envelope `evt-pump-7-41`, not a mutable subject they can modify during dispatch.
3. The sensor learns that the committed reading was accepted. Subscriber latency after durable publication does not change that committed result.
4. Alert handles the event and advances only its own checkpoint to `41`. If the same event is redelivered after a lost acknowledgement, its event ID lets the observer deduplicate it.
5. The alternative Indexer error schedules a retry or dead letter on the Indexer subscription only. Alert remains acknowledged, ingestion remains committed, and unrelated observers continue to progress.

### Edge cases

- **Ordering:** observers that require equipment chronology consume per-equipment sequences and detect gaps; global ordering across all equipment is unnecessary and expensive.
- **Retries:** at-least-once delivery repeats events after acknowledgements are lost, so alert observers deduplicate and index writes are idempotent.
- **Partial failure:** one failing observer is isolated in its own subscription and dead-letter path rather than preventing unrelated observers from progressing.
- **Memory pressure:** slow consumers need bounded queues and backpressure or discard policies instead of an ever-growing pending-event list.
- **Subscription lifecycle:** reentrant subscribe or unsubscribe calls during notification need a defined snapshot or iteration rule, and registrations must be removable to avoid unwanted retention.

The event record should describe a fact already committed, not expose a mutable subject that observers can alter during notification.

**Sketch** (illustrative pseudocode, not runnable):

```text
TelemetryIngest.onReading(reading):
    event = eventStore.appendCommittedFact(
        reading,
        nextEquipmentSequence(reading.equipment)
    )
    bus.publishDurably(event)
    return Committed(event.id)

SubscriptionRegistry.subscribe(subscription):
    registry.addIndependent(subscription)  # own queue and checkpoint

Subscription.dispatchLoop():
    batch = queue.receiveBounded()
    for event in batch:
        if checkpoint.includes(event.id):
            continue
        result = observer.handle(event)
        if result.succeeded:
            checkpoint.advance(event.id, event.equipmentSeq)
        else:
            retryPolicy.scheduleOrDeadLetter(event, result)
            # this subscription fails without cancelling peer subscriptions
```

## When to Use / When Not to Use

Use when:
- One committed state change must reach several unknown or changing parties, such as status feeds, UI refreshes, or alerts.
- Subscribers should attach and detach at runtime through a stable event and acknowledgement contract.
- Delivery order, retry behavior, and consumer isolation can be made explicit for the chosen synchronous or durable transport.

Avoid when:
- Only one fixed receiver exists; a direct call is easier to trace and test until real fan-out appears.
- A central coordinator must choose recipients or orchestrate responses from many peers; Mediator or an explicit workflow better expresses that routing.
- Strict global ordering or exactly-once side effects are required; Observer alone cannot provide them, so use an ordered log, transactional workflow, and idempotent consumer design as appropriate.

## Examples

Links to runnable code (same scenario, four languages):

- `examples/elixir/observer/`
- `examples/dart/observer/`
- `examples/go/observer/`
- `examples/rust/observer/`

Expected outcome: each trace demonstrates telemetry ingestion or publication, redelivery/deduplication guidance, bounded-subscription behavior, and a failing subscriber routed to a dead-letter path without stopping healthy processing. Elixir, Dart, and Go also print per-equipment sequencing guidance; Rust prints queue counts and the committed-fact rule. Output wording, event identifiers, and line counts vary by language.

Rendered output and source: [Example Gallery](../../examples/gallery.md#observer).

## Anti-pattern / Failure Mode

- **Misuse:** the subject's notification loop doubles as a hidden business workflow with hard-coded subscriber assumptions.
- **Review signal:** adding or reordering observers changes the subject's committed result.

The operational failure is **unbounded invisible coupling**. A subscriber that publishes back into the same subject can create cycles, while strong registration references can retain disposed UI or service objects. Mutable envelopes let one consumer rewrite what later consumers observe, and shared queues make the slowest observer determine everyone's backlog. Review for cycle detection or publication depth limits, idempotent event payloads, explicit unsubscribe ownership, per-subscription queue depth and age metrics, and tests proving that one throwing or permanently failing observer cannot prevent peer checkpoints from advancing.

## Related

- [Mediator](mediator.md) — Observer broadcasts one subject's facts; Mediator centralizes routing and coordination among many colleagues.
- [Event-Driven](../../architecture/system/event-driven.md) — adds broker, persistence, retry, and service boundaries to the notification idea.
- [Backpressure](../../principles/distributed-systems.md#48-backpressure-principle) — bounds fan-out work when consumers cannot match publication rate.

## Exercise

1. Register a Push observer beside Alert and Indexer, publish `pump-7` sequence `42`, then unregister Indexer and publish sequence `43`. Verify Push receives both events, Indexer receives only its subscribed event, and TelemetryIngest requires no channel-specific branch.
2. Configure Indexer to fail permanently and Alert to succeed, then redeliver the same event after Alert's acknowledgement is lost. Verify Alert deduplicates by event ID, Indexer alone reaches the dead-letter path, and both subscription queues remain within their configured bounds.

## Self-check

- Why should subscription registration be tested separately from notification? <details><summary>Answer</summary>Registration determines membership before a fact exists. Publishing cannot repair a missing or stale registration, and a notification test alone may miss leaks, duplicate subscriptions, or incorrect unsubscribe behavior.</details>
- An indexer timeout currently prevents email delivery in a synchronous loop. What two boundaries could isolate it? <details><summary>Answer</summary>Contain each observer call and continue with explicit error reporting, or use independent durable subscriptions with separate queues and retry policies. The latter also removes subscriber latency from ingestion but adds operational delivery semantics.</details>
- Does adding a durable queue provide exactly-once alerting? <details><summary>Answer</summary>No. Acknowledgement loss can still redeliver an event. The alert consumer needs event-ID deduplication or another idempotency mechanism, and the queue needs a documented retry and dead-letter policy.</details>
