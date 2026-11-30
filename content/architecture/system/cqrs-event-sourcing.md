# CQRS + Event Sourcing

## Intent

Separate the model that handles writes from the model that serves reads, and persist state changes as an immutable sequence of events that is the source of truth.

## When It Helps

- Reads and writes have very different shapes — complex transactional writes versus fast, denormalized queries.
- Audit history matters: you must answer not just the current state but how it got there.
- Rebuilding views, replaying history, or deriving new projections from past facts is valuable.

## Structure

```mermaid
flowchart LR
  Clients -->|commands| Write[Write Model]
  Write --> Log[(Event Log: immutable, append-only)]
  Log --> Projector[Projectors]
  Projector --> R1[(Read Model: Orders View)]
  Projector --> R2[(Read Model: Search Index)]
  Clients -->|queries| R1
  Clients -->|queries| R2
```

**Deployment unit:** write side, projectors, and read stores deploy as separate units fed by the same log.
**Communication:** commands flow into the write model; events flow out of the log into projectors; queries never touch the write model directly.
**Data ownership:** the event log is the authoritative truth; read models are disposable projections that can be rebuilt from it at any time.

## Rules

1. All state changes append immutable events to the log — never update or delete past events in place.
2. The write model validates commands; the read models serve queries; neither does the other's job.
3. Projectors must be replayable: any read model can be dropped and rebuilt solely from the event log.
4. Event schema evolution is additive — old events stay readable so replays keep working.

## Illustrative Snippet

> Illustrative pseudocode — not runnable.

```text
# sketch: commands -> events -> projections
command: PlaceOrder(cart) -> write model validates -> append:
  events: [order.initiated, order.paid, order.shipped]

projector order-view:
  on order.initiated -> insert row {status: pending}
  on order.paid      -> update row {status: paid}
  on order.shipped    -> update row {status: shipped}

query: get_order(id) reads order-view (never the log directly)
rebuild: drop order-view, replay events 1..N -> identical view
```

## Trade-offs

- Benefit: read/write scaling and a complete audit trail — queries stay fast on tailored views while every state change remains replayable history.
- Benefit: temporal insight — past states can be reconstructed and new views derived without migrating the write path.
- Cost: two models to maintain plus projector lag — reads are eventually consistent and debugging spans commands, log, and projections.
- Cost: event-schema and storage discipline — the immutable log grows forever and needs versioning, retention, and replay tooling.

## When to Use / When Not to Use

Use when:
- Reads and writes scale or evolve differently; audit/replay matters.

Avoid when:
- Simple CRUD with one model sufficing — the split adds cost.

## Anti-pattern / Failure Mode

- Misuse: Applying CQRS to every aggregate, duplicating models with no scaling need.
- Review signal: Event log with no schema evolution plan.
- See [depth](depth/cqrs-event-sourcing.md) for failure walkthrough and edge cases.

## Related Patterns

- [Event-Driven](event-driven.md) — shares events and brokers, but this pattern adds read/write separation and a persistent log as truth; event-driven alone is only about async delivery.
- [Microservices](microservices.md) — a service can adopt CQRS internally while still exposing a normal API to other services.
- [Modular Monolith](modular-monolith.md) — a module can use event sourcing for its own state without distributing the whole system.
- [Event Sourcing (#51)](../../principles/distributed-systems.md#51-event-sourcing-principle) and [CQRS (#52)](../../principles/distributed-systems.md#52-cqrs-command-query-responsibility-segregation) — principle summaries.
- [Event-Driven Payments](../../practice/event-driven-payments.md) — replayable payments exercise.
