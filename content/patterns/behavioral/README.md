# Behavioral Patterns

> Part of the unified study index: [Home](../../../index.md) · canonical comparisons in [selection guide](../../../guides/selection.md#1-patterns).

Behavioral patterns organize communication, responsibility, and change over time. Start by asking **who owns the next decision**: a caller, a handler chain, a command invoker, an expression tree, a mediator, an object's current state, or a fixed algorithm skeleton.

## Before you start

Understand delegation and composition, then read one representative interaction before memorizing participant names. Each lesson includes a structural view for ownership and a behavioral view for trigger, ordering, result, and failure. Runnable examples use the same core scenario in Elixir, Dart, Go, and Rust, with language-specific output formats.

## Suggested study order

1. [Strategy](strategy.md) — the caller injects one interchangeable algorithm step.
2. [State](state.md) — the object's own lifecycle status determines behavior and transitions.
3. [Template Method](template-method.md) — a fixed skeleton calls subclass-supplied steps.
4. [Observer](observer.md) — a subject notifies independent subscribers of a change.
5. [Command](command.md) — a request becomes an object with execution, queue, audit, or undo semantics.
6. [Chain of Responsibility](chain-of-responsibility.md) — handlers process or forward a request until a terminal outcome.
7. [Iterator](iterator.md) — traversal state and completion rules stay outside the collection's storage.
8. [Mediator](mediator.md) — a hub coordinates peer interactions instead of a direct mesh.
9. [Memento](memento.md) — an originator snapshots restorable state without exposing its internals.
10. [Interpreter](interpreter.md) — composable expressions evaluate a small, explicitly bounded language.
11. [Visitor](visitor.md) — an operation traverses stable element types through double dispatch.

## Compare by variation and ownership

- **Strategy versus State versus Template Method:** Strategy is external algorithm selection, State is internal lifecycle-driven behavior, and Template Method is inheritance-based variation inside a fixed skeleton.
- **Chain versus Mediator:** a chain forwards along a handler sequence, while a mediator coordinates a network of colleagues.
- **Command versus Memento:** Command represents an action and its execution context; Memento represents restorable state. They can combine when undo needs both an operation and prior state.
- **Observer versus Mediator:** Observer broadcasts without knowing subscriber behavior; Mediator coordinates interactions among known colleague roles.
- **Iterator versus Visitor:** Iterator controls how elements are traversed; Visitor controls what operation is performed on each visited element.

Use the [canonical pattern router](../../../guides/selection.md#confused-pairs) for the detailed comparisons. As you study, explain one failure path for each pattern—unhandled request, duplicate notification, stale transition, invalid expression, or unsupported element—because that is where ownership boundaries become visible.
