# Onion Architecture

## Intent

Put the domain model at the center and wrap it in concentric rings so that every dependency points inward toward the model, never outward toward infrastructure.

## When It Helps

- The domain is rich — entities, value objects, and rules deserve protection from UI and persistence concerns.
- Multiple outer concerns (web UI, background jobs, several databases) orbit one stable core.
- You want infrastructure to be a replaceable outer ring rather than something the domain knows about.

## Structure

```mermaid
flowchart TB
  subgraph Rings["Onion rings (outer → inner)"]
    INFRA["Infrastructure<br/>(DB, web, messaging)"] --> APP["Application services<br/>(workflows, DTOs)"]
    APP --> DOMAIN_SVC["Domain services<br/>(domain operations)"]
    DOMAIN_SVC --> MODEL(["Domain model<br/>(entities, value objects)"])
  end
```

## Rules

1. The domain model at the center depends on nothing outside itself.
2. Each ring may depend only on rings inside it — never on an outer ring.
3. Outer rings implement interfaces declared by inner rings (dependency inversion at every boundary).
4. Cross-cutting concerns (logging, configuration) live in the outer rings and are injected inward, never imported by the model.

## Illustrative Snippet

> Illustrative pseudocode — not runnable.

```text
# sketch of the inward-dependency boundary

center DomainModel:             # depends on nothing
  entity Order { items, total }
  rule: total = sum(items) + tax(items)

ring DomainServices:            # depends only on the model
  function price(order: Order):
    return order.total           # pure domain operation

ring ApplicationServices:       # depends inward
  function checkout(cart, store: OrderRepository):
    order = DomainModel.build(cart)
    return store.save(order)     # repository interface declared inside

outer Infrastructure:           # implements inner interfaces
  repository SqlOrders implements OrderRepository:
    function save(order): database.insert("orders", order)
```

## Trade-offs

- Benefit: the domain model stays pure and stable while UI and infrastructure churn around it.
- Cost: several rings and interface boundaries to maintain, which is heavyweight when the domain is thin.

## When to Use / When Not to Use

Use when:
- Domain purity matters most and infrastructure must stay outside concentric rings.

Avoid when:
- UI-driven app where domain is thin — MVC/MVVM is enough.

## Anti-pattern / Failure Mode

- Misuse: Application services leaking into domain entities.
- Review signal: Domain package importing infrastructure.
- See [depth](depth/onion.md) for failure walkthrough and edge cases.

## Related Patterns

- [Hexagonal](hexagonal.md) — centers on ports and adapters rather than a domain-model core, but shares inward dependencies.
- [Clean](clean.md) — nearly the same ring idea with entities and use cases named as the inner layers.
- [Layered](layered.md) — simpler horizontal alternative when a rich domain core is overkill.
- [Dependency Rule](../../principles/architecture.md#22-dependency-rule) — the rule onion enforces.
