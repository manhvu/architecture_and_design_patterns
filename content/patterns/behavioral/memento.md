# Memento

## Intent

Capture an object's state as a sealed snapshot so it can be restored later without exposing its internals.

## Motivation

A text editor types freely but must undo back to an earlier draft. Letting the undo stack poke at the editor's buffers couples history to editing guts. A snapshot object that the editor fills and later replays lets history store opaque drafts while only the editor reads them.

## Structure

```mermaid
flowchart LR
  Editor[Editor Originator] --> Snap[Snapshot Memento]
  Keeper[History Caretaker] --> Snap
  Editor --> Keeper
```

- Originator (Editor) — creates snapshots of itself and restores from them; the only one that reads snapshot contents.
- Memento (Snapshot) — an opaque saved state; exposes nothing to outsiders.
- Caretaker (History) — stores and returns snapshots without inspecting them.

## Consequences

- Benefit: undo works without breaking encapsulation; the caretaker never learns the originator's internals.
- Cost: snapshots consume memory — cap history depth or store deltas for large states.

## When to Use / When Not to Use

Use when:
- Users need undo, rollback, or checkpoints over state you want to keep private.
- Snapshot/restore must not couple history code to internal fields.

Avoid when:
- State is huge and copied often, or callers legitimately need structured access — prefer explicit save/load or commands storing deltas.

## Examples

- `examples/elixir/memento/`
- `examples/dart/memento/`
- `examples/go/memento/`
- `examples/rust/memento/`

Expected outcome: typing extends the draft, a snapshot is kept, and restore prints the earlier text.

## Anti-pattern / Failure Mode

- Misuse: Snapshots taken so often that memory grows without a restore need.
- Review signal: Mementos exposing internals they were meant to encapsulate.
- See [depth](depth/memento.md) for edge cases and failure walkthrough.

## Related

- [Command](command.md) — snapshots make undo safe.
- [Prototype](../creational/prototype.md) — restore later vs clone now.
- [Deterministic Testing](../../principles/testing.md#75-deterministic-testing) — snapshots help reproduce failures.

## Exercise

Keep two snapshots and add undo-twice support. Then cap history at depth 1 and document which restore now fails and why.

## Self-check

- Who may read a snapshot's contents? <details><summary>Answer</summary>Only the originator that made it — the caretaker stores and returns it blindly.</details>
- Memento vs Command for undo: what differs? <details><summary>Answer</summary>Memento restores saved state snapshots; Command replays inverse actions. Snapshots are simpler but heavier.</details>
- What bounds memory use? <details><summary>Answer</summary>History depth caps, delta snapshots, or discarding redo branches on new edits.</details>
