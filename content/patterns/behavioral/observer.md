# Observer

## Intent

Let one subject broadcast updates to any number of subscribers without knowing who they are.

## Motivation

An online order changes status to "shipped" and both email and SMS services must react. Calling each notifier directly from the order wires the order to every channel — adding push means editing order code. Letting notifiers subscribe to the order and receive a broadcast keeps the order focused on status while channels come and go freely.

## Structure

```mermaid
flowchart LR
  Order[Order Subject] --> E[Email Observer]
  Order --> S[SMS Observer]
  E --> Order
  S --> Order
```

- Subject (Order) — keeps the subscriber list and broadcasts each status change.
- Observers (Email, SMS) — register themselves and react when notified; never polled.

## Consequences

- Benefit: subjects and channels evolve independently; adding a channel means adding a subscriber, not editing the subject.
- Cost: broadcast order is loose and cascading updates can surprise — document whether notification is synchronous and reentrancy-safe.

## When to Use / When Not to Use

Use when:
- One state change must reach many unknown or changing parties (status feeds, UI refresh, alerts).
- Subscribers should attach and detach at runtime.

Avoid when:
- Only one fixed receiver exists, or update order and exactly-once delivery are critical — prefer direct calls or a queue.

## Examples

- `examples/elixir/observer/`
- `examples/dart/observer/`
- `examples/go/observer/`
- `examples/rust/observer/`

Expected outcome: one order-status change notifies both the email and SMS channels.

## Anti-pattern / Failure Mode

- Misuse: Broadcasts where every follower mutates shared state during notification.
- Review signal: Update storms from cascaded notifications with no ordering guarantees.
- See [depth](depth/observer.md) for edge cases and failure walkthrough.

## Related

- [Mediator](mediator.md) — broadcasts vs hub routing.
- [Event-Driven](../../architecture/system/event-driven.md) — in-process broadcast vs broker-decoupled services.
- [Backpressure](../../principles/distributed-systems.md#48-backpressure-principle) — bound fan-out under load.

## Exercise

Add a push notifier, then unsubscribe SMS and re-broadcast. Confirm only email and push react, with no edit to the order's broadcast logic.

## Self-check

- Who holds the subscriber list? <details><summary>Answer</summary>The subject — observers only register and react, they never track each other.</details>
- Push vs pull updates: what differs? <details><summary>Answer</summary>Push sends the new state inside the notification; pull sends "changed" and observers query back. The example pushes the status line.</details>
- Observer vs Mediator: what differs? <details><summary>Answer</summary>Observer is one-to-many broadcast with no routing; Mediator is many-to-many with the hub choosing recipients.</details>
