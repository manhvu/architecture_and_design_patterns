# Strategy

## Intent

Package each variant of one step behind a common interface so the caller can swap variants at runtime without rewriting its flow.

## Motivation

A shop checkout totals an order the same way every time, but payment differs:
card talks to a gateway, cash just opens a drawer, wallet calls a phone API.
Branching inside the order code for each method grows brittle — every new
method edits the same function and risks breaking the others. Strategy moves
each payment into its own unit and lets the order hold whichever one is
selected.

## Structure

```mermaid
flowchart LR
  Order[Order Context] --> Pay[PayMethod Strategy]
  Pay --> CardPay[Card Payment]
  Pay --> CashPay[Cash Payment]
  Pay --> WalletPay[Wallet Payment]
```

- Context (Order) — owns the flow and the currently chosen method; delegates the pay step.
- Strategy (PayMethod) — the shared payment step contract.
- Concrete strategies — CardPay, CashPay, WalletPay with distinct steps.

## Consequences

- Benefit: new methods plug in without editing order flow; each method stays testable alone.
- Cost: more small units to discover; caller must still choose correctly, which can push selection logic elsewhere.

## When to Use / When Not to Use

Use when:
- Multiple variants of one step swap at runtime or per configuration.
- You want to test each variant without running the whole flow.

Avoid when:
- Only one variant exists and none is foreseen, or variants differ in flow shape rather than one step.

## Examples

- `examples/elixir/strategy/`
- `examples/dart/strategy/`
- `examples/go/strategy/`
- `examples/rust/strategy/`

Expected outcome: paying $100 by card then by cash prints two distinct lines with the same total.

## Anti-pattern / Failure Mode

- Misuse: A strategy interface with one implementation and no expected variants.
- Review signal: Callers switching on type tags instead of injecting the variant.
- See [depth](depth/strategy.md) for edge cases and failure walkthrough.

## Related

- [State](state.md) — caller picks vs object transitions.
- [Template Method](template-method.md) — inject the step vs subclass it.
- [Order Pipeline](../../practice/order-pipeline.md) — strategies isolate payment variants.

## Exercise

Add a wallet method that charges a $1 fee. Total must still print $101 for wallet and $100 for others. Do not edit the order flow file beyond registering the new method.

## Self-check

- Who owns variant selection? <details><summary>Answer</summary>The caller/Context wiring, not the strategies — strategies only execute.</details>
- Strategy vs if-else: what changed? <details><summary>Answer</summary>Branching moved from inline conditionals to polymorphic delegation; adding a method adds a unit instead of editing a function.</details>
- When would State fit better? <details><summary>Answer</summary>When the object itself changes behavior as its internal status evolves, not when the caller picks a method.</details>
