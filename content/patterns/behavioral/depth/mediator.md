# Mediator — Depth

> Main page: [mediator](../mediator.md).

## Basic Recap

Mediator centralizes interactions among a set of colleagues so they communicate
through a coordinator rather than holding references to one another. Each
colleague focuses on its own capability and reports relevant events or requests.
The mediator decides how capabilities collaborate for a shared workflow. This
reduces a mesh of dependencies, but it also concentrates workflow knowledge that
must be kept explicit and testable.

## Complex Scenario

An order fulfillment coordinator mediates inventory, payment, shipment, and
customer-notification components. Inventory reports reservation results to the
mediator, which decides when payment capture can proceed and when shipment
instructions are allowed. Components do not call one another directly or infer
the overall order state. The mediator records workflow progress and emits
notifications only after meaningful fulfillment transitions.

**Edge cases**

- **Partial failure:** Payment may succeed after inventory reserved but before
  shipment creation fails; the mediator needs a durable recovery path and a
  compensation decision instead of simply returning an exception.
- **Retries:** Redelivered colleague events must be deduplicated by event and
  order identifiers so payment capture and notifications happen once logically.
- **Concurrency:** Reservation and cancellation events can arrive concurrently;
  order versioning or serialized processing prevents the mediator from acting on
  an obsolete state.

The mediator should coordinate domain transitions, while colleagues retain the
rules and technical details of their own operations.

**Sketch** (illustrative pseudocode, not runnable):

```text
FulfillmentMediator.on(event):
    if eventJournal.alreadyHandled(event.id):
        return
    order = orders.lockAndLoad(event.orderId)
    transition = workflow.decide(order, event)

    for action in transition.actions:
        actionJournal.dispatchOnce(action.key, action)
    orders.saveWithVersion(order, transition.newVersion)
    eventJournal.markHandled(event.id)

Inventory.onReserved(result):
    mediator.on(InventoryReserved(result.orderId, result.lines))
```

## Anti-Pattern / Failure Modes

- **Misuse symptom:** The mediator absorbs validation, pricing, database access,
  vendor protocols, and every new feature until colleagues are anemic wrappers.
  Direct colleague calls then reappear for exceptions, producing both a god
  mediator and the original tangled mesh.
- **Review signal:** Watch for a mediator with many unrelated event types,
  mutable workflow state not persisted across restarts, and colleagues importing
  one another's implementation classes. Tests should replay duplicate and
  out-of-order events; dashboards need durable workflow steps rather than one
  opaque `processOrder` duration.