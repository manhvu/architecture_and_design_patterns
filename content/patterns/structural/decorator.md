# Decorator

## Intent

Wrap an object in add-on layers that extend its description and cost, keeping the base untouched and add-ons freely combinable.

## Motivation

A cafe sells black coffee for $2, with milk and sugar as add-ons. Baking every combination into subclasses (milky coffee, sweet coffee, milky-sweet coffee) explodes with each new extra, and editing the base for every topping risks breaking the plain drink. A decorator wraps any coffee: milk adds its label and price around the inner drink, sugar does the same, so plain and loaded drinks share one composable chain.

## Structure

```mermaid
flowchart LR
  Client --> Drink[Coffee Contract]
  Drink --> Plain[Black Coffee]
  Drink --> Milk[Milk Add-on]
  Drink --> Sugar[Sugar Add-on]
  Milk --> Drink
  Sugar --> Drink
```

- Component (Coffee) — the shared drink contract with description and cost steps.
- Concrete component (Black Coffee) — the plain $2 base drink.
- Decorators (Milk, Sugar) — hold an inner coffee and extend its description and cost.

## Consequences

- Benefit: add-ons combine in any order at runtime with no subclass explosion; the base never changes.
- Cost / trade-off: long chains are harder to inspect than one flat object, and order-sensitive add-ons can surprise.

## When to Use / When Not to Use

Use when:

- Features layer onto a base in arbitrary combinations chosen at runtime.
- You want to extend behavior without subclassing or editing the base.

Avoid when:

- Combinations are fixed and few — plain variants or parameters are clearer than chains.
- Add-on order silently changes meaning and callers cannot be trusted to order correctly.

## Examples

Links to runnable code (same scenario, four languages):

- `examples/elixir/decorator/`
- `examples/dart/decorator/`
- `examples/go/decorator/`
- `examples/rust/decorator/`

Expected outcome: the plain coffee prints at $2 and the milk-plus-sugar drink prints at $3.

## Anti-pattern / Failure Mode

- Misuse: Stacking decorators until no one knows the effective behavior.
- Review signal: Order-dependent decorator stacks with surprising interactions.
- See [depth](depth/decorator.md) for edge cases and failure walkthrough.

## Related

- [Composite](composite.md) — wrappers vs trees.
- [Proxy](proxy.md) — add duties vs control access to the same interface.
- [Open/Closed](../../principles/solid.md#2-openclosed-principle-ocp) — extend behavior without editing the component.

## Exercise

Add a whipped-cream decorator costing $2. A black coffee with cream must print $4, and stacking cream twice must print $6, with no edits to existing add-ons.

## Self-check

- Where does the extra price live? <details><summary>Answer</summary>In each decorator — it adds its own amount around the inner drink's cost.</details>
- Decorator vs subclassing: what changed? <details><summary>Answer</summary>Combinations compose at runtime by nesting instead of being frozen as classes.</details>
- What is the main debugging risk? <details><summary>Answer</summary>Deep chains hide which layer contributed what; order and identity get harder to trace.</details>
