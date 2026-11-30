# Abstract Factory

## Intent

Provide one doorway that builds a whole matching set of related parts so clients never mix incompatible pieces.

## Motivation

A UI kit ships buttons and checkboxes that must match: light theme parts go
together, dark theme parts go together. Scattering `if theme == dark` through
the app mixes light buttons with dark boxes. An abstract factory returns a
theme-consistent family from one call, and the app only talks to abstract
button and checkbox roles.

## Structure

```mermaid
flowchart LR
  App --> Factory[Theme Factory]
  Factory --> Light[Light Theme Factory]
  Factory --> Dark[Dark Theme Factory]
  Light --> LB[Light Button]
  Light --> LC[Light Checkbox]
  Dark --> DB[Dark Button]
  Dark --> DC[Dark Checkbox]
```

- Abstract factory — creates button + checkbox without naming concrete kinds.
- Concrete factories — Light and Dark factories returning matching pairs.
- Abstract products — Button, Checkbox roles; concrete products fill each theme.

## Consequences

- Benefit: theme consistency by construction; swapping themes swaps one factory.
- Cost: adding a new product kind (e.g., slider) touches every factory.

## When to Use / When Not to Use

Use when:
- Several related parts must vary together as a family.

Avoid when:
- Only one product kind exists or families never change together.

## Examples

- `examples/elixir/abstract-factory/`
- `examples/dart/abstract-factory/`
- `examples/go/abstract-factory/`
- `examples/rust/abstract-factory/`

Expected outcome: rendering light then dark prints a matched button + checkbox line per theme.

## Anti-pattern / Failure Mode

- Misuse: Forcing a family abstraction over products that never need to match.
- Review signal: Families where callers mix parts from different variants.
- See [depth](depth/abstract-factory.md) for edge cases and failure walkthrough.

## Related

- [Factory Method](factory-method.md) — one kind vs a family.
- [Builder](builder.md) — family selection vs step-by-step assembly.
- [Abstract Factory depth](depth/abstract-factory.md) — edge cases for variant consistency.

## Exercise

Add a high-contrast factory producing its own button + checkbox without editing client render code.

## Self-check

- What breaks if you mix factories? <details><summary>Answer</summary>Theme mismatch — a light button with a dark checkbox — which the pattern prevents by sourcing both from one factory.</details>
- How is this different from Builder? <details><summary>Answer</summary>Factory delivers a ready family at once; Builder assembles one complex thing step by step.</details>
