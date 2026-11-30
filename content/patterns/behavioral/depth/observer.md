# Observer — Depth

> Main page: [observer](../observer.md).

## Basic Recap

Observer establishes a one-to-many notification relationship in which a subject
announces changes without depending on concrete subscribers. Observers register
interest and react through a common notification contract. The subject owns the
change and subscription mechanism, while observers own their responses. Delivery
semantics—synchronous or queued, ordered or unordered, at-most-once or
at-least-once—are additional design choices, not guarantees supplied by the
pattern name.

## Complex Scenario

A warehouse telemetry subject publishes equipment temperature changes to an
alerting observer, a search indexer, and a maintenance predictor. New analytical
consumers can subscribe without modifying sensor ingestion. A local event bus
dispatches durable event envelopes containing equipment identity, sequence, and
event identifier. Alert delivery remains isolated from indexing cost so a slow
analytical observer cannot block ingestion of every reading.

**Edge cases**

- **Ordering:** Observers that require equipment chronology consume per-equipment
  sequences and detect gaps; global ordering across all equipment is unnecessary
  and expensive.
- **Retries:** At-least-once delivery repeats events after acknowledgements are
  lost, so alert observers deduplicate and index writes are idempotent.
- **Partial failure:** One failing observer is isolated in its own subscription
  and dead-letter path rather than preventing unrelated observers from progress.
- **Memory pressure:** Slow consumers need bounded queues and backpressure or
  discard policies instead of an ever-growing pending-event list.

The event record should describe a fact already committed, not expose a mutable
subject that observers can alter during notification.

**Sketch** (illustrative pseudocode, not runnable):

```text
TelemetryIngest.onReading(reading):
    event = eventStore.append(reading, nextEquipmentSequence)
    bus.publishDurably(event)

Subscription.dispatchLoop():
    batch = queue.receiveBounded()
    for event in batch:
        result = observer.handle(event)
        if result.succeeded:
            checkpoint.advance(event.id)
        else:
            retryPolicy.scheduleOrDeadLetter(event, result)
```

## Anti-Pattern / Failure Modes

- **Misuse symptom:** The subject synchronously calls observers that perform
  email, database writes, and further publications on its critical path.
  Observer lists become hidden business orchestration, and notification cycles
  recursively trigger the same changes.
- **Review signal:** Look for strong references that prevent unsubscribe,
  mutable events, observers throwing through the publisher, and no documented
  ordering or retry contract. Rising pending-queue depth, repeated event IDs,
  and latency tied to the slowest subscriber are operational signs that the
  simple pattern needs an explicit delivery architecture.