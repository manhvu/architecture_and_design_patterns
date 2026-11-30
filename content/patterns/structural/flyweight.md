# Flyweight

## Intent

Share one copy of heavy repeated state across many small objects, keeping per-item data tiny so large collections stay cheap.

## Motivation

A text view renders 1000 glyphs, but only two font styles appear: bold and italic. Storing a full font description inside every glyph repeats the same heavy data a thousand times and bloats memory. A flyweight factory keeps one shared record per style and hands the same record to every glyph using it, so 1000 glyphs reference just 2 shared styles and reuse the font data 998 times.

## Structure

```mermaid
flowchart LR
  View --> Factory[Style Factory]
  Factory --> Bold[Shared Bold Style]
  Factory --> Italic[Shared Italic Style]
  View --> Glyph[Glyph x1000]
  Glyph --> Bold
  Glyph --> Italic
```

- Flyweight (Font Style) — the shared, heavy, reusable state.
- Factory — hands out one record per style and reuses it on repeat requests.
- Context (Glyph) — a lightweight item holding its position plus a reference to a shared style.
- Client (View) — requests styles through the factory instead of building new copies.

## Consequences

- Benefit: memory drops sharply when shared state dominates and repeats — 1000 glyphs cost 2 style records.
- Cost / trade-off: shared records must stay unchangeable (or carefully guarded); splitting shared from per-item state adds design effort.

## When to Use / When Not to Use

Use when:

- Many items repeat a small set of heavy states (glyphs, tiles, particles with shared textures).
- Shared state can be kept immutable and looked up cheaply.

Avoid when:

- Items barely repeat — the factory and lookup cost outweigh the savings.
- The "shared" state keeps changing per item, forcing copies anyway.

## Examples

Links to runnable code (same scenario, four languages):

- `examples/elixir/flyweight/`
- `examples/dart/flyweight/`
- `examples/go/flyweight/`
- `examples/rust/flyweight/`

Expected outcome: rendering 1000 glyphs reports 2 shared styles and the reuse count.

## Anti-pattern / Failure Mode

- Misuse: Sharing state that is rarely repeated, adding lookup cost for no gain.
- Review signal: Shared state mutated through one user affecting others.
- See [depth](depth/flyweight.md) for edge cases and failure walkthrough.

## Related

- [Prototype](../creational/prototype.md) — share repeatable state vs clone a tuned copy.
- [Singleton](../creational/singleton.md) — one shared owner vs many shared values.
- [Bounded Resource](../../principles/performance.md#58-bounded-resource-principle) — share to bound memory.

## Exercise

Add a third style (underline) used by 50 of the glyphs. The factory must still hold exactly 3 shared records, and the reuse count must update accordingly.

## Self-check

- What is shared vs per-glyph? <details><summary>Answer</summary>Font style records are shared; each glyph keeps only its own position and a style reference.</details>
- Why must shared state stay immutable? <details><summary>Answer</summary>One edit would leak into every glyph using that record — sharing requires stability.</details>
- When does Flyweight lose? <details><summary>Answer</summary>When states rarely repeat; then the cache saves little and adds lookup overhead.</details>
