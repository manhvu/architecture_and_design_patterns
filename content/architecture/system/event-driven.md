# Event-Driven

## Intent

Let services react to things that happened — published events — instead of calling each other directly, so producers and consumers stay decoupled in time and knowledge.

## When It Helps

- Workflows fan out: one action (order placed) should trigger many reactions (billing, email, analytics).
- Producers should not wait for or even know their consumers.
- Load is spiky and consumers should drain work at their own pace.

## Structure

```mermaid
flowchart LR
  P1[Producer: Checkout] -->|publishes order.placed| Broker[(Event Broker)]
  Broker --> C1[Consumer: Billing]
  Broker --> C2[Consumer: Notifications]
  Broker --> C3[Consumer: Analytics]
  C1 --> DB1[(Billing DB)]
  C2 --> DB2[(Notifications Store)]
  C3 --> DB3[(Analytics Store)]
```

**Deployment unit:** producers, consumers, and the broker each deploy and scale independently.
**Communication:** asynchronous event delivery through a broker (queue/stream log style); producers never call consumers directly.
**Data ownership:** each consumer owns its store and builds it from the events it subscribes to; the broker owns only transient delivery, not domain truth.

## Rules

1. Producers publish facts about what happened, never commands telling a specific consumer what to do.
2. Consumers own their subscription position and must handle duplicate or out-of-order delivery idempotently.
3. Event schemas evolve backward-compatibly; breaking changes ship as new event versions or new topics.
4. The broker is infrastructure: business rules live in producers and consumers, not in routing configuration.

## Illustrative Snippet

> Illustrative pseudocode — not runnable.

```text
# sketch: broker-based async delivery
topic: order.placed (v2: {order_id, total, items[]})

producer checkout:
  on payment_accepted -> publish(order.placed, {...})

consumer billing:
  on order.placed -> charge(total)  # idempotent on order_id

consumer notifications:
  on order.placed -> send_email(items)  # retries on failure
```

## Trade-offs

- Benefit: loose coupling and elastic scaling — add consumers without touching producers, and let slow consumers lag without blocking checkout.
- Benefit: resilience to bursts — the broker buffers spikes so producers stay fast while consumers catch up.
- Cost: eventual consistency and observability gaps — tracing a single user request across topics, retries, and replays is harder than following one call chain.
- Cost: broker operations — schema registry, partition sizing, retention, dead-letter handling, and replay tooling become permanent upkeep.

## When to Use / When Not to Use

Use when:
- Reactions across services with temporal decoupling via a broker.

Avoid when:
- Request/response with strong consistency needs — prefer direct calls or CQRS reads.

## Anti-pattern / Failure Mode

- Misuse: Assuming broker delivery equals exactly-once processing without idempotent consumers.
- Review signal: Unordered consumers depending on global event order.
- See [depth](depth/event-driven.md) for failure walkthrough and edge cases.

## Related Patterns

- [Microservices](microservices.md) — services frequently use events as their decoupling mechanism.
- [CQRS + Event Sourcing](cqrs-event-sourcing.md) — differs by centering on a persistent event log plus separate read/write models, not just broker delivery.
- [Serverless](serverless.md) — functions pair naturally with events as triggers that scale to zero between bursts.
- [CQRS & Event Sourcing](cqrs-event-sourcing.md) — broker reactions vs log-as-truth.
- [Observer](../../patterns/behavioral/observer.md) — in-process precursor.
- [Idempotency](../../principles/distributed-systems.md#38-idempotency-principle) — retries are safe only with idempotent consumers.
