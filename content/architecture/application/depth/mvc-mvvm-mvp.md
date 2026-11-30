# MVC / MVVM / MVP — Depth

> Main page: [mvc-mvvm-mvp](../mvc-mvvm-mvp.md).

## Basic Recap

MVC, MVP, and MVVM separate rendering, user intent, presentation decisions, and domain state in different ways. MVC controllers mediate input, MVP presenters drive a passive view through an interface, and MVVM exposes observable state for declarative binding. None of these variants gives a view permission to own business policy or direct persistence. The best choice usually follows the platform's rendering and binding model.

## Complex Scenario

A retailer maintains a server-rendered catalog, a desktop receiving terminal, and a reactive mobile inventory app. The catalog uses MVC, the terminal uses MVP because its widget toolkit lacks binding, and mobile uses MVVM. All three display the same stock policy through a domain service, but their synchronization mechanisms differ. A new real-time price feed now updates every visible item several times per second.

```mermaid
flowchart LR
  Browser["Catalog browser"] <--> Controller["MVC controller"]
  Controller --> Model["Stock and pricing model"]
  Model --> Controller
  Terminal["Receiving view"] <--> Presenter["MVP presenter"]
  Presenter <--> Model
  Mobile["Mobile view"] <-- "declarative binding" --> ViewModel["MVVM view-model"]
  ViewModel --> Model
  Feed["Real-time price feed"] --> Model
  Model --> Policy["Domain stock policy"]
```

**Scaling walkthrough.** A tenfold price-event burst triggers a binding update for every cell, queues work on the mobile UI thread, and retains obsolete view-models through undisposed feed subscriptions. Screens drop frames while memory climbs, and the MVP terminal repeats individual widget updates. Mitigate by conflating updates to the latest snapshot, batching renders at a measured cadence, disposing subscriptions with screen lifecycle, and moving diff computation off the UI thread.

**Edge cases** — concurrent edits need a visible conflict state, retries need stable submission keys, and out-of-order feed messages need sequence checks before binding. Partial failure should leave the last confirmed model visible with a stale-data indicator rather than clearing the screen.

**Sketch** (illustrative pseudocode, not runnable):

```text
view_model InventoryScreen:
  state: {rows, pending_submission, stale, error}
  on_start:
    subscription = price_feed
      .conflate_to_latest()
      .batch_every(100ms)
      .observe_on(ui_scheduler)
      .subscribe(render_state)
  on_stop: subscription.dispose()

presenter ReceivingScreen:
  submit(command):
    view.show_pending(command.idempotency_key)
    result = stock_service.apply(command)
    view.render_once(result)  # no domain rules in widgets
```

## Failure Modes / Trade-offs

- **Massive coordinator:** controllers, presenters, or view-models absorb navigation, validation, caching, and business rules. A coordinator that imports every service is a review warning.
- **Two sources of truth:** widgets, observable fields, and the domain model each hold editable copies, producing flicker and lost input. Define ownership and one synchronization direction per field.
- **Binding opacity:** generated subscriptions outlive screens or hide expensive work. Profile allocation and UI-thread time rather than assuming declarative code is cheap.
- **Variant trade-off:** explicit MVC/MVP wiring is easy to trace but verbose; MVVM reduces manual updates but demands lifecycle and binding expertise.

**State review.** For every editable field, identify the authoritative owner and when user input is committed; otherwise model refreshes can overwrite work in progress.

**Lifecycle review.** Test backgrounding, rotation, navigation away, and reconnection because subscriptions and presenter references usually fail at transitions rather than initial render.

**Accessibility review.** Presentation state should expose progress, stale data, and errors semantically so each view variant can announce them rather than encoding meaning only in color or layout.

- **Testing trade-off:** passive views and observable state support headless tests, but rendering tests remain necessary for layout, focus, accessibility, and actual binding behavior.
- **Performance trade-off:** batching reduces render pressure but delays feedback, so critical submission state should bypass the batch used for routine price changes.
- **Portability trade-off:** sharing a domain model across variants is realistic; sharing widget-specific presenters or view-models usually imports platform assumptions.

### Constraint-based use / avoid

| Constraint | Recommendation |
|---|---|
| Framework already provides conventional server controllers | **Use MVC** instead of introducing a second presentation abstraction. |
| Legacy widgets and a hard requirement for headless UI tests | **Use MVP** with a narrow passive-view interface. |
| Reactive platform plus frequent, high-volume state changes | **Use MVVM cautiously**, with update conflation, lifecycle disposal, and frame-time budgets. |
| Two developers maintaining a few static forms | **Avoid** elaborate triads; simple view code plus domain services has lower cost. |