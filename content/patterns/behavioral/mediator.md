# Mediator

## Intent

Centralize communication among colleague objects behind a mediator that owns routing and workflow coordination. Colleagues report events or requests to that hub instead of holding references to one another and managing the interaction mesh themselves.

## Motivation

In a chat room, Alice can message Bob, new users can join, and moderators can mute a sender. If every user stores every other user and checks every recipient's mute state, adding a participant or routing rule changes code across the whole mesh. The visible result is duplicated recipient logic and inconsistent delivery decisions.

A chat-room mediator gives each user one destination for outgoing messages and one source for incoming delivery. The room owns membership, recipient resolution, and muting, while users retain message creation and display. Adding a user or changing routing policy then modifies the hub and its directory rather than every pairwise relationship.

## Structure

**How to read this diagram:** colleagues communicate through the concrete room, not with each other. The room implements the mediator contract and owns routing in both directions; the colleague contract keeps senders and recipients independent of concrete peer types.

```mermaid
flowchart LR
  Alice["Alice<br/>colleague"] -->|send message| Room["ChatRoom<br/>concrete mediator"]
  Bob["Bob<br/>colleague"] -->|send message| Room
  Room -->|deliver routed message| Alice
  Room -->|deliver routed message| Bob
  Room -->|implements| Mediator["Mediator<br/>coordination contract"]
  Alice -->|implements| Colleague["Colleague<br/>send and receive contract"]
  Bob -->|implements| Colleague
```

- **Alice and Bob (colleagues)** — create, send, and display messages while knowing only their mediator-facing contract.
- **Colleague** — defines how participants report events and receive routed communication without exposing peer references.
- **Mediator** — defines the coordination boundary through which colleagues interact.
- **ChatRoom (concrete mediator)** — owns membership, recipient selection, mute policy, and delivery order; it does not absorb each user's rendering behavior.

## Consequences

- **Benefit:** many-to-many dependencies become colleague-to-mediator dependencies, and interaction rules gain one testable, auditable owner.
- **Benefit:** colleagues can evolve or be tested with a mediator contract instead of loading the entire peer mesh.
- **Cost:** workflow knowledge concentrates in the hub, which can become a god object and a central availability or contention point.
- **Boundary condition:** central coordination does not remove distributed failure. The mediator needs durable state, idempotent actions, version checks, and explicit recovery when some colleagues have already acted.

## Basic Recap

Colleagues keep their own capabilities; the mediator decides how those capabilities collaborate. This replaces implicit peer-to-peer orchestration with explicit routed interactions and shared workflow state. The benefit disappears if the mediator absorbs every colleague's domain rules or if direct exception paths recreate the old mesh. Observer distributes notifications, while Mediator makes workflow-specific routing and next-step decisions.

## Complex Scenario

An order fulfillment coordinator mediates inventory, payment, shipment, and customer notification. Inventory reports reservation results to the mediator, which decides when payment capture can proceed; payment outcomes determine whether shipment instructions are allowed. No component calls another directly or infers the overall order state. The mediator journals events and actions, advances versioned order state, and sends customer notifications only after meaningful fulfillment transitions.

**Scenario handoff:** chat users become fulfillment colleagues, `ChatRoom` becomes `FulfillmentMediator`, and messages become reservation, payment, and shipment events. Recipient routing becomes workflow routing to the next capability, while mute policy corresponds to rules that suppress premature notifications. The constraint that changes is consistency: one colleague may succeed before another fails, so the hub must isolate that failure and record compensation instead of merely throwing an exception.

### Worked collaboration and failure-isolation trace

Start with `InventoryReserved(evt-41, order=ord-9, expectedVersion=0)`. Payment capture succeeds and produces `PaymentCaptured(evt-42, expectedVersion=1)`. The alternatives show shipment creation succeeding or returning `ShipmentFailed(evt-43, expectedVersion=2)` after payment has already been captured.

**How to read this diagram:** every colleague reports to the mediator, and only the mediator dispatches the next action. The failure branch does not pretend the order shipped; it records compensation, refunds through payment, and routes a failure notification without any direct shipment-to-payment call.

```mermaid
sequenceDiagram
  autonumber
  participant Inventory
  participant Mediator as FulfillmentMediator
  participant Journal as WorkflowJournal
  participant Payment
  participant Shipment
  participant Notification

  Inventory->>Mediator: on(evt-41, ord-9, reserved, version=0)
  Mediator->>Journal: beginEventOnce(evt-41) and lock order version 0
  Journal-->>Mediator: new event and current state
  Mediator->>Payment: dispatchOnce(ord-9:capture, capture payment)
  Payment-->>Mediator: PaymentCaptured(evt-42, version=1)
  Mediator->>Journal: save payment_pending version 1
  Mediator->>Shipment: dispatchOnce(ord-9:ship, create shipment)

  alt Shipment created
    Shipment-->>Mediator: ShipmentCreated(evt-43, version=2)
    Mediator->>Journal: save shipped version 3
    Mediator->>Notification: dispatchOnce(ord-9:shipped, notify success)
    Notification-->>Mediator: customer notified
  else Shipment fails after payment capture
    Shipment--xMediator: ShipmentFailed(evt-43, version=2)
    Mediator->>Journal: save compensation_needed and isolate failure
    Mediator->>Payment: dispatchOnce(ord-9:refund, compensate capture)
    Payment-->>Mediator: RefundRecorded for ord-9
    Mediator->>Notification: dispatchOnce(ord-9:failed, notify failure)
    Mediator->>Journal: save compensated version 3 with no shipped claim
  end
```

### Walkthrough and observable outcome

1. Inventory reports `evt-41` only to the mediator. The journal proves it is new and the order version matches before any action is selected.
2. The mediator dispatches payment capture with the stable action key `ord-9:capture`. Payment reports success back to the mediator, which records `payment_pending` at version 1.
3. Only the mediator instructs shipment. Inventory and payment do not know shipment's concrete type or address.
4. If shipment is created, the mediator records `shipped` and dispatches exactly one success notification. The observable outcome is shipped state with an auditable action sequence.
5. If shipment fails, the exception is contained at the workflow boundary. The mediator records `compensation_needed`, requests a refund through payment, sends a failure notification, and records compensated state. It never emits a shipped notification or asks shipment to call payment itself.

### Edge cases

- **Partial failure:** payment may succeed before shipment creation fails. Durable workflow state and a compensation decision are required across retries and process restarts.
- **Retries:** redelivered colleague events must be deduplicated by event ID, and action keys such as `ord-9:capture` prevent logically repeated capture, shipment, refund, or notification.
- **Concurrency:** reservation and cancellation can arrive together. Version checks or serialized per-order processing prevent an obsolete event from advancing current state.
- **Mediator failure:** the hub can crash after a colleague commits but before the journal saves. Recovery must reconcile action records and colleague outcomes rather than assuming no action occurred.
- **Backpressure and isolation:** one slow colleague should not block unrelated orders; bounded queues and per-order processing limit contention without bypassing routing rules.

**Sketch** (illustrative pseudocode, not runnable):

```text
FulfillmentMediator.on(event):
    if eventJournal.alreadyHandled(event.id):
        return Duplicate
    order = orders.lockAndLoad(event.orderId)
    if order.version != event.expectedVersion:
        return Stale

    transition = workflow.decide(order, event)
    for action in transition.actions:
        actionJournal.dispatchOnce(action.key, action)
    orders.saveWithVersion(order, transition.newVersion)
    eventJournal.markHandled(event.id)
    return transition.outcome

Inventory.onReserved(result):
    mediator.on(InventoryReserved(result.eventId, result.orderId, result.version))

Shipment.onFailed(result):
    mediator.on(ShipmentFailed(result.eventId, result.orderId, result.version))
```

## When to Use / When Not to Use

Use when:
- Several colleagues participate in a shared workflow and direct calls create a mesh that makes routing changes ripple across components.
- Next-action selection, notification policy, deduplication, and recovery deserve an explicit coordination owner.
- Colleagues can retain their domain operations behind stable event and action contracts.

Avoid when:
- Two components communicate over one fixed path; a direct call is easier to follow and has fewer moving parts.
- The only requirement is one-to-many notification without workflow decisions; Observer is the smaller mechanism.
- Centralization would merely move all domain logic into one god object. Split policies or keep direct module boundaries when no collaboration problem exists.

## Examples

Links to runnable code (same fulfillment scenario, four languages):

- `examples/elixir/mediator/`
- `examples/dart/mediator/`
- `examples/go/mediator/`
- `examples/rust/mediator/`

Expected outcome: all four programs route reservation work through a fulfillment mediator and report duplicate-event handling plus shipment-failure or compensation behavior. Elixir returns capture and compensation action lists and rejects a stale version; Go traces reserved, paid, compensation, duplicate, and stale-cancel states; Dart reports routed actions, duplicate suppression, failure state, cancellation, and version mismatch; Rust exercises payment and shipment dispatch, duplicate suppression, and partial shipment failure. Action sets and line counts intentionally differ, so no shared four-line output is claimed.

Rendered output and source: [Example Gallery](../../examples/gallery.md#mediator).

## Anti-pattern / Failure Mode

- **Misuse:** the mediator absorbs every colleague's domain rule until it becomes a god object.
- **Review signal:** colleagues are anemic wrappers that cannot be tested without starting the complete workflow hub.

Watch also for direct colleague calls reappearing as exception paths, unrelated event types accumulating in one coordinator, and mutable workflow state that disappears on restart. Centralization makes missing idempotency and version checks more consequential because one opaque failure can affect many orders. Keep validation, pricing, vendor protocols, and storage details with their owning colleagues or focused policies. Replay duplicate and out-of-order events in tests, inject failure after every external action, and inspect durable transition metrics rather than timing one opaque `processOrder` call.

## Related

- [Observer](observer.md) — Observer publishes one-to-many notifications; Mediator chooses workflow-specific recipients and next actions among colleagues.
- [Facade](../structural/facade.md) — Facade simplifies entry into a subsystem for callers; Mediator coordinates interactions among peers inside a collaboration.
- [Chat Router](../../practice/chat-router.md) — applies centralized routing and reversible moderation to a concrete collaboration workflow.

## Exercise

1. Add a shipment failure after successful payment to one runnable example. Verify that no shipped notification is emitted, a compensation action is dispatched once, and replaying the failure event does not issue a second refund.
2. Deliver an older reservation event after cancellation and verify stale-version rejection without changing current state. For the introductory chat room, add a third user and a mute rule, then show that muted messages produce an explicit routing outcome and that users still contain no mute-list or peer-routing logic.

## Self-check

- Why does a mediator not eliminate failure handling? <details><summary>Answer</summary>It centralizes coordination, but colleagues can still fail after earlier side effects. Durable transitions, idempotent actions, and compensation remain necessary.</details>
- What distinguishes a mediator from a god object? <details><summary>Answer</summary>A mediator owns collaboration and routing while colleagues retain substantive domain behavior. If all validation, protocols, and business rules move into the hub, the boundary has collapsed.</details>
- When is Observer sufficient? <details><summary>Answer</summary>When subscribers only need notification of a published event and no central object must choose workflow-specific recipients, sequence next actions, or recover partial collaboration.</details>
