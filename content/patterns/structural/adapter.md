# Adapter

## Intent

Let a client written against one interface reuse a class built for a different interface by placing a translator between them, so neither side needs rewriting.

## Motivation

A report sender knows a single step: `print(doc)`. The office printer, however, is an older model that only understands `old_print(text)` with its own setup quirks. Rewriting the sender for one machine is wasteful, and replacing a working printer is expensive. An adapter offers the `print(doc)` shape the sender expects and forwards each call to the legacy machine in the form it understands, so the new code and the old device cooperate.

## Structure

```mermaid
flowchart LR
  Client --> Target
  Target --> Adapter[Adapter]
  Adapter --> Adaptee[Adaptee]
```

- Client — the report sender; only knows the `print(doc)` shape.
- Target — the `print(doc)` contract the client depends on.
- Adapter — implements the target contract and translates each call for the old device.
- Adaptee — the legacy printer with the mismatched `old_print(text)` step.

## Consequences

- Benefit: existing, tested code gets reused through a new interface without editing either side.
- Cost / trade-off: one more layer to follow when debugging; translating awkward mismatches can add noticeable overhead or complexity.

## When to Use / When Not to Use

Use when:

- A working class has the behavior you need but speaks a different interface than your client expects.
- You want to isolate third-party or legacy quirks behind your own interface.

Avoid when:

- Both sides are new and yours to design — agree on one interface instead of planning an adapter.
- The mismatch is behavioral, not just spelling — a translator cannot fix different meanings.

## Examples

Links to runnable code (same scenario, four languages):

- `examples/elixir/adapter/`
- `examples/dart/adapter/`
- `examples/go/adapter/`
- `examples/rust/adapter/`

Expected outcome: printing one document through the adapter shows the client call plus the legacy printer receiving it.

## Anti-pattern / Failure Mode

- Misuse: Wrapping everything in adapters instead of fixing the contract once.
- Review signal: Chains of adapters translating between adapters.
- See [depth](depth/adapter.md) for edge cases and failure walkthrough.

## Related

- [Facade](facade.md) — fit an old interface vs simplify a subsystem.
- [Proxy](proxy.md) — different interface vs same interface with control.
- [Postel's Law](../../principles/api.md#78-postels-law-robustness-principle) — tolerant readers pair well with adapters.

## Exercise

Add a second legacy device whose step is `fax(number, text)`. Wrap it in a new adapter behind the same `print(doc)` contract (send to a fixed number) without touching the client. Both adapters must print their two lines.

## Self-check

- Who owns the translation? <details><summary>Answer</summary>The adapter — the client keeps its interface and the adaptee keeps its implementation.</details>
- Adapter vs rewriting the old class: what changed? <details><summary>Answer</summary>The old class stays untouched; compatibility logic lives in a separate, replaceable unit.</details>
- When is an adapter the wrong fix? <details><summary>Answer</summary>When the two sides mean different things by the call — translation only bridges shape, not semantics.</details>
