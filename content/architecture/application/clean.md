# Clean Architecture

## Intent

Arrange the system as concentric rings around entities and use cases with one strict rule: source-code dependencies may only point inward.

## When It Helps

- Long-lived product where frameworks, UI toolkits, and databases will be replaced during its lifetime.
- Teams need a shared vocabulary: entities (what the business is), use cases (what it does), adapters (how it connects).
- Testability matters — use cases should run with in-memory gateways and no framework boot.

## Structure

```mermaid
flowchart TB
  subgraph Rings["Clean rings (outer → inner)"]
    FW["Frameworks & drivers<br/>(web, DB, devices)"] --> ADAPT["Interface adapters<br/>(controllers, presenters, gateways)"]
    ADAPT --> UC(["Use cases<br/>(application rules)"])
    UC --> ENT(["Entities<br/>(business rules)"])
  end
```

## Rules

1. Dependency rule: inner rings know nothing about outer rings; all dependencies point inward.
2. Use cases orchestrate entities and declare the gateway interfaces they need; outer rings implement them.
3. Interface adapters convert between external formats (HTTP, SQL rows) and the plain data that use cases accept.
4. Frameworks and drivers are details in the outermost ring and are never referenced by name from use cases or entities.

## Illustrative Snippet

> Illustrative pseudocode — not runnable.

```text
# sketch of the dependency-rule boundary

inner Entities:
  entity Order { items, total }
  rule place_valid(cart): cart is non-empty

inner UseCases:
  function checkout(cart, orders: OrderGateway, notify: Notifier):
    check place_valid(cart)        # pure business orchestration
    id = orders.save(build(cart))
    notify.sent(id)
    return id

outer InterfaceAdapters:
  controller CheckoutController:
    on POST(cart_json): return checkout(parse(cart_json), SqlOrders, EmailNotify)
  gateway SqlOrders implements OrderGateway:
    function save(order): database.insert("orders", order)
```

## Trade-offs

- Benefit: business rules are fully decoupled from delivery and persistence, so frameworks become replaceable details.
- Cost: the most ceremony of the ring family — four layers of mapping for even small features.

## When to Use / When Not to Use

Use when:
- Long-lived product where frameworks and databases will be replaced.
- Teams needing shared vocabulary of entities and use cases with fast in-memory tests.

Avoid when:
- Small CRUD app where four rings add ceremony without benefit.

## Anti-pattern / Failure Mode

- Misuse: Use cases referencing framework types directly.
- Review signal: Cannot run business tests without booting the framework.
- See [depth](depth/clean.md) for failure walkthrough and edge cases.

## Related Patterns

- [Onion](onion.md) — same inward-pointing rings, centered on the domain model rather than entities plus use cases.
- [Hexagonal](hexagonal.md) — same isolation through interfaces, framed as ports and adapters instead of rings.
- [Vertical Slice](vertical-slice.md) — alternative that cuts across rings to keep one feature's code together.
- [Dependency Rule](../../principles/architecture.md#22-dependency-rule) — the strict form of the rule.
- [Modular Monolith Orders](../../practice/modular-monolith-orders.md) — clean inside module boundaries.
