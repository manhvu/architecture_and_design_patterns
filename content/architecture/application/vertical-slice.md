# Vertical Slice Architecture

## Intent

Organize code by feature slice — each slice owns its request, handler, and persistence for one capability — instead of spreading every feature across shared technical layers.

## When It Helps

- Features evolve independently and rarely share logic (e.g. checkout vs. reporting vs. notifications).
- Teams want small, deletable units: removing a feature means removing one folder, not edits across layers.
- High-churn product where minimizing cross-feature coupling matters more than maximizing code reuse.

## Structure

```mermaid
flowchart LR
  subgraph App["Application"]
    S1["Slice: Place order<br/>(request + handler + store)"]
    S2["Slice: Add review<br/>(request + handler + store)"]
    S3["Slice: Send receipt<br/>(request + handler + mailer)"]
  end
  S1 --> DB1[("Orders table")]
  S2 --> DB2[("Reviews table")]
  S3 --> MTA["Mail service"]
  SHARED["Shared kernel<br/>(only true common code)"] -.-> S1
  SHARED -.-> S2
  SHARED -.-> S3
```

## Rules

1. Each slice contains everything its feature needs (input model, handler, validation, persistence) and is importable by nothing else.
2. Slices never call each other directly; shared behavior goes through explicit messages/events or a tiny shared kernel.
3. Cross-cutting code (auth, logging, pipelines) is composed around slices, not placed inside them.
4. New features start as new slices; resist adding a shared abstraction until the third duplication.

## Illustrative Snippet

> Illustrative pseudocode — not runnable.

```text
# sketch of one self-contained slice

slice PlaceOrder:                  # everything for this feature, together
  request PlaceOrder(items, address)
  handler execute(request):
    validate(request)              # validation lives in the slice
    total = price(request.items)
    id = database.insert("orders", {request, total})
    publish_event("order_placed", id)

slice AddReview:                   # a second slice, independent
  request AddReview(order_id, stars, note)
  handler execute(request):
    validate(request)
    database.insert("reviews", request)
# note: neither slice imports the other
```

## Trade-offs

- Benefit: features stay cohesive and evolvable — changes land in one place and dead features delete cleanly.
- Cost: some duplication across slices, and without discipline the shared kernel either starves or swells.

## When to Use / When Not to Use

Use when:
- Features evolve independently and cross-layer changes dominate.

Avoid when:
- Shared domain rules must stay uniform across slices — add a shared kernel or switch to Layered.

## Anti-pattern / Failure Mode

- Misuse: Slices duplicating the same domain logic with drift.
- Review signal: No shared contracts where consistency matters.
- See [depth](depth/vertical-slice.md) for failure walkthrough and edge cases.

## Related Patterns

- [Layered](layered.md) — the technical-layer organization that slices replace; compare before choosing.
- [Clean](clean.md) — can be combined per-slice (each slice with its own mini use case) when rules need rigor.
- [Hexagonal](hexagonal.md) — slices can each expose their own ports if swappable infrastructure matters.
- [Small Batch](../../principles/development.md#87-small-batch-principle) — slices ship independently.
- [Multi-Tenant SaaS](../../practice/multi-tenant-saas.md) — slices isolate tenants.
