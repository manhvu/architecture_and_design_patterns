# Visitor

## Intent

Add new operations to a family of shapes without editing the shapes, by moving each operation into a visitor object the shapes accept.

## Motivation

A drawing holds circles and squares. Area math lives naturally with each shape, but each new report — export, pricing, validation — would force every shape file open for edits. Letting shapes accept a visitor and call back into it flips the dependency: new operations arrive as new visitors, and shapes only keep one stable accept method.

## Structure

```mermaid
flowchart LR
  Client[Client] --> V[Shape Visitor]
  V --> Area[Area Visitor]
  V --> Export[Export Visitor]
  Circle[Circle Element] --> V
  Square[Square Element] --> V
```

- Elements (Circle, Square) — hold their own data and expose one accept method.
- Visitor (Area, Export) — implements one operation across every element type.
- Client — pairs elements with whichever visitor it needs.

## Consequences

- Benefit: new operations cost one new visitor, zero shape edits; all of one operation's logic sits together.
- Cost: adding a new shape type forces every visitor to grow a branch — cheap operations, pricey elements.

## When to Use / When Not to Use

Use when:
- Element types are stable but operations over them keep growing (area, export, pricing, checks).
- You want each operation's cross-type logic in one reviewable unit.

Avoid when:
- New element types appear often — every addition ripples through all visitors (prefer plain polymorphism then).

## Examples

- `examples/elixir/visitor/`
- `examples/dart/visitor/`
- `examples/go/visitor/`
- `examples/rust/visitor/`

Expected outcome: an area visitor prices a circle and a square, then an export visitor reports both shapes.

## Anti-pattern / Failure Mode

- Misuse: A visitor over an unstable element set — every new element breaks all visitors.
- Review signal: Visitors that need private element internals to work.
- See [depth](depth/visitor.md) for edge cases and failure walkthrough.

## Related

- [Iterator](iterator.md) — add operations vs walk storage.
- [Composite](../structural/composite.md) — operate over stable trees.
- [Open/Closed](../../principles/solid.md#2-openclosed-principle-ocp) — new operations without editing elements.

## Exercise

Add a triangle element — update every visitor and note the ripple. Then add a perimeter visitor touching no element files, and compare the two change shapes.

## Self-check

- Who changes when a new operation appears? <details><summary>Answer</summary>Only the new visitor — elements keep their single accept method untouched.</details>
- Who changes when a new element appears? <details><summary>Answer</summary>Every visitor needs a new branch, which is this pattern's main cost.</details>
- How does accept dispatch work? <details><summary>Answer</summary>Double dispatch: the element's accept calls back the visitor method for its own type, so the operation picks the right branch per element.</details>
