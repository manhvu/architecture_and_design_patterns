# MVC / MVVM / MVP

## Intent

Separate user-interface concerns — what is shown, what the user does, and how the two stay in sync — so views stay thin and UI logic stays testable without booting a screen.

## When It Helps

- The application has significant UI surface (forms, navigation, state updates) that would tangle without a pattern.
- Designers and developers iterate on views while logic must keep working headlessly under test.
- You need to pick the UI wiring that matches your platform's conventions rather than forcing one shape everywhere.

## Structure

```mermaid
flowchart LR
  subgraph MVC["MVC"]
    U1["View"] --> C1["Controller"]
    C1 --> M1[("Model")]
    M1 --> U1
  end
  subgraph MVP["MVP"]
    U2["View"] <--> P2["Presenter"]
    P2 <--> M2[("Model")]
  end
  subgraph MVVM["MVVM"]
    U3["View"] <-->|data binding| VM3["ViewModel"]
    VM3 --> M3[("Model")]
  end
```

## Rules

1. Views render state and forward user intent; they never contain business rules or direct data access.
2. In MVC, controllers handle input and mediate between view and model; the model notifies views of changes.
3. In MVP, the presenter owns all view logic behind a view interface, and the view delegates every decision to it.
4. In MVVM, the view binds declaratively to an observable view-model; the view-model never holds a reference to view widgets.

## Illustrative Snippet

> Illustrative pseudocode — not runnable.

```text
# sketch of the view / coordination boundary

view OrderScreen:                    # all three variants keep this thin
  on submit_pressed(items): delegate.submit(items)
  show_confirmation(id): display("Order " + id + " placed")

coordinator OrderPresenter_or_ViewModel:   # presenter or view-model
  function submit(items):                   # no widget imports here
    id = OrderService.place(items)
    view.show_confirmation(id)              # presenter calls view interface,
                                            # or view-model publishes id for binding
```

## Trade-offs

- Benefit: UI logic becomes unit-testable and views become replaceable, since rendering is decoupled from decisions.
- Cost: extra types and indirection (presenters, view-models, bindings) that outweigh the gain for trivial screens.

## Comparison

| Variant | What it separates | When to choose it |
|---------|-------------------|-------------------|
| MVC (Model–View–Controller) | Input handling (controller) from rendering (view) and domain state (model) | Server-rendered or framework-conventional apps where the framework already routes input to controllers |
| MVP (Model–View–Presenter) | View logic behind a view interface so the presenter drives a passive view | Platforms without data binding (e.g. classic desktop, WinForms-style, legacy mobile) where explicit presenter control and unit tests matter |
| MVVM (Model–View–ViewModel) | View state as an observable view-model that the view binds to declaratively | XAML / reactive / modern front-end stacks with data binding, where two-way sync without manual view updates pays off |

## When to Use / When Not to Use

Use when:
- UI-heavy client needing separated presentation, state, and view logic per platform norms.

Avoid when:
- Headless service with no UI — the separation adds no value.

## Anti-pattern / Failure Mode

- Misuse: Business rules living in controllers/view-models with no testable core.
- Review signal: Massive view-controllers doing persistence and formatting.
- See [depth](depth/mvc-mvvm-mvp.md) for failure walkthrough and edge cases.

## Related Patterns

- [Layered](layered.md) — these UI patterns typically live inside the presentation layer of a layered app.
- [Vertical Slice](vertical-slice.md) — each slice can own its small MVC/MVVM triad so UI wiring stays feature-local.
- [Hexagonal](hexagonal.md) — UI adapters (controllers, presenters, view-models) are the driving adapters of a hexagon.
- [Separation of Concerns](../../principles/general-design.md#9-separation-of-concerns-soc) — the UI form of the split.
- [Observer](../../patterns/behavioral/observer.md) — view updates via broadcasts.
