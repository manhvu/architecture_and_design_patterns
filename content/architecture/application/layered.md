# Layered Architecture

## Intent

Organize code into stacked horizontal layers so that each layer only uses the layer directly beneath it, keeping UI, business logic, and data access cleanly separated.

## When It Helps

- Small to medium team building a conventional business application (e.g. internal tools, CRUD systems).
- Requirements are fairly stable and the domain logic is simple enough to live in one middle layer.
- You want a structure every developer recognizes on day one, without extra abstractions.

## Structure

```mermaid
flowchart TB
  P["Presentation<br/>(UI / Controllers)"] --> B["Business Logic<br/>(Services / Rules)"]
  B --> DA["Data Access<br/>(Repositories / Queries)"]
  DA --> DB[("Database")]
```

## Rules

1. Presentation may call Business Logic, but never Data Access or the database directly.
2. Business Logic may call Data Access, but never Presentation.
3. Data Access owns all persistence details; upper layers never write SQL or touch connection objects.
4. Dependencies point strictly downward — no layer calls upward and no layer skips a level.

## Illustrative Snippet

> Illustrative pseudocode — not runnable.

```text
# sketch of the layer boundary

layer Presentation:
  on submit_order(request):
    # may only talk to the layer below
    result = Business.OrderService.place(request.items)
    render(result)

layer Business:
  function place(items):
    validate(items)
    total = price(items) + tax(items)
    return DataAccess.OrderStore.save(items, total)

layer DataAccess:
  function save(items, total):
    # only layer allowed to touch persistence
    return database.insert("orders", {items, total})
```

## Trade-offs

- Benefit: simple, familiar separation that keeps UI and SQL out of each other's way.
- Cost: rigid layering can force trivial logic through every level, and the business layer tends to become a catch-all as the system grows.

## When to Use / When Not to Use

Use when:
- Small team, uniform stack, CRUD-heavy app with stable layers.

Avoid when:
- One feature routinely cuts across all layers with independent deploy needs — consider Vertical Slice.

## Anti-pattern / Failure Mode

- Misuse: Every feature edits every layer with circular imports between them.
- Review signal: Changes that touch 4+ layers for one field.
- See [depth](depth/layered.md) for failure walkthrough and edge cases.

## Related Patterns

- [Hexagonal](hexagonal.md) — keeps the same idea of isolating business logic but replaces stacked layers with ports and adapters.
- [Vertical Slice](vertical-slice.md) — organizes the same code by feature instead of by technical layer.
- [MVC / MVVM / MVP](mvc-mvvm-mvp.md) — a finer-grained split for structuring just the presentation layer above.
- [Modular Monolith](../system/modular-monolith.md) — layering inside enforced module boundaries.
- [Separation of Concerns](../../principles/general-design.md#9-separation-of-concerns-soc) — the principle behind the layers.
