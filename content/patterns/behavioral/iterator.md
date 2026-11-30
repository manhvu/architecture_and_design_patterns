# Iterator

## Intent

Walk through a collection's items one by one without exposing how the collection stores them.

## Motivation

A music app keeps a playlist internally as a list, but the player screen should not depend on that choice — tomorrow the storage could become a stream or a paged cache. Giving the playlist its own traversal object lets the screen ask "first song, next song, done?" while the list stays private and free to change.

## Structure

```mermaid
flowchart LR
  Client[Player Client] --> It[Playlist Iterator]
  It --> Songs[Playlist Collection]
  Songs --> S1[Song A]
  Songs --> S2[Song B]
  Songs --> S3[Song C]
```

- Collection (Playlist) — owns the items and creates iterators; never hands out the raw list.
- Iterator — tracks position and answers first/next/done.
- Client (Player) — consumes items through the iterator only.

## Consequences

- Benefit: traversal logic lives in one place; the collection can change storage and support several simultaneous walks.
- Cost: a tiny extra object per traversal; trivial for in-memory lists but worth noting.

## When to Use / When Not to Use

Use when:
- Callers must visit every item but must not depend on storage details or index math.
- You need multiple traversal styles (forward, shuffle, filtered) over one collection.

Avoid when:
- The collection is a plain list nobody hides, and callers already iterate it directly with no pain.

## Examples

- `examples/elixir/iterator/`
- `examples/dart/iterator/`
- `examples/go/iterator/`
- `examples/rust/iterator/`

Expected outcome: the three playlist songs print in order without the client touching the raw list.

## Anti-pattern / Failure Mode

- Misuse: An iterator that exposes the storage it was meant to hide.
- Review signal: Callers depending on iteration order that was never promised.
- See [depth](depth/iterator.md) for edge cases and failure walkthrough.

## Related

- [Composite](../structural/composite.md) — walk trees uniformly.
- [Observer](observer.md) — pull iteration vs push broadcasts.
- [Information Hiding](../../principles/general-design.md#14-information-hiding-principle) — the principle behind the curtain.

## Exercise

Add a shuffle iterator that visits the same three songs in a different fixed order. The player code must work unchanged with either iterator.

## Self-check

- What stays hidden from the client? <details><summary>Answer</summary>The storage shape and indexing — the client only sees first/next/done, never the underlying list.</details>
- How do two simultaneous walks coexist? <details><summary>Answer</summary>Each walk gets its own iterator object with its own position, both reading the same collection.</details>
- Why not just expose the list? <details><summary>Answer</summary>Exposing it locks the storage choice and lets callers mutate or index it; the iterator keeps one traversal contract while storage evolves.</details>
