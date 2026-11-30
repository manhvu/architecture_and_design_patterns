# Prototype

## Intent

Copy a ready-made example instead of rebuilding the same setup from scratch.

## Motivation

A game spawns dozens of goblins sharing base stats with small tweaks (one is
faster, one hits harder). Constructing each through the full setup repeats
asset loads and risks drift. A prototype keeps one tuned goblin and clones it,
then adjusts only what differs.

## Structure

```mermaid
flowchart LR
  Client --> Proto[Prototype Registry]
  Proto --> Goblin[Base Goblin]
  Goblin --> CloneA[Clone A: faster]
  Goblin --> CloneB[Clone B: stronger]
```

- Prototype — cloning contract returning an independent copy.
- Concrete prototype — base goblin knowing how to duplicate itself.
- Clones — copies tweaked after cloning without touching the original.

Adaptation note: in Elixir prefer copying immutable maps/structs; in Rust derive
Clone; the lesson is clone-then-tweak, not a clone keyword.

## Consequences

- Benefit: fast varied copies without rerunning heavy setup; new variants need no new classes.
- Cost: deep vs shallow copy mistakes; hidden sharing when nested state stays linked.

## When to Use / When Not to Use

Use when:
- Many similar objects differ slightly and setup is costly or repetitive.

Avoid when:
- Copies must stay linked to the original or construction is already trivial.

## Examples

- `examples/elixir/prototype/`
- `examples/dart/prototype/`
- `examples/go/prototype/`
- `examples/rust/prototype/`

Expected outcome: cloning a base goblin twice prints base plus two tweaked copies with independent stats.

## Anti-pattern / Failure Mode

- Misuse: Cloning shared mutable state so copies interfere with each other.
- Review signal: Clones that need deep-copy fixes on every use — the prototype is not self-contained.
- See [depth](depth/prototype.md) for edge cases and failure walkthrough.

## Related

- [Builder](builder.md) — build fresh vs clone then tweak.
- [Flyweight](../structural/flyweight.md) — share repeatable state vs copy a tuned example.
- [Memento](../behavioral/memento.md) — snapshot for restore vs clone for reuse.

## Exercise

Add a third clone with different health and prove editing it leaves the base unchanged.

## Self-check

- Shallow vs deep copy risk? <details><summary>Answer</summary>Nested mutable parts may stay shared after a shallow copy; deep copy duplicates them.</details>
- Prototype vs Factory? <details><summary>Answer</summary>Prototype copies an existing instance; Factory builds a new one from parameters.</details>
