# Monolithic

## Intent

One codebase, one executable, one deployment: the whole system ships and runs as a single unit.

## When It Helps

- A small team (roughly 1–8 developers) building the first version of a product.
- The domain boundaries are still unclear and likely to shift.
- Operational simplicity matters more than independent scaling of parts.

## Structure

```mermaid
flowchart TB
  Clients --> App[Single Application]
  App --> UI[UI Module]
  App --> Logic[Business Logic Module]
  App --> DataAccess[Data Access Module]
  DataAccess --> DB[(Shared Database)]
```

**Deployment unit:** one artifact (single binary, container, or package) replicated as a whole.
**Communication:** in-process function calls between modules; external clients use one entry point.
**Data ownership:** a single shared database owned by the whole application.

## Rules

1. All modules ship together — no module may be deployed or versioned alone.
2. Cross-module calls stay in-process; do not add network hops inside the monolith.
3. All data access goes through the data-access module, never directly from UI code.
4. Scaling means replicating the entire application behind a load balancer.

## Illustrative Snippet

> Illustrative pseudocode — not runnable.

```text
# sketch: one deployable, modules call each other in-process
deployable: shop-app v1.4
  modules: [web-ui, catalog, checkout, data-access]

request -> web-ui -> catalog.list_items()
request -> web-ui -> checkout.place_order()
checkout.place_order() -> data-access.save(order)
```

## Trade-offs

- Benefit: simplest to build, test, and deploy — one pipeline, one artifact, and easy end-to-end debugging.
- Benefit: in-process calls keep latency low and refactoring across modules cheap while the product is young.
- Cost: scaling is coarse — a busy checkout path forces replication of the entire app, wasting resources.
- Cost: a single failure or slow dependency can take down everything, and the codebase gets harder to split as it grows.

## When to Use / When Not to Use

Use when:
- Solo project or early product with one team and one deployable.

Avoid when:
- Independent scaling or deploy per capability outweighs ops cost — consider Modular Monolith first, then Microservices.

## Anti-pattern / Failure Mode

- Misuse: A 'modular' monolith with no boundaries — big ball of mud.
- Review signal: One slow dependency stalling the whole deploy.
- See [depth](depth/monolithic.md) for failure walkthrough and edge cases.

## Related Patterns

- [Modular Monolith](modular-monolith.md) — keeps one deployment but enforces strict module boundaries as a stepping stone out.
- [Microservices](microservices.md) — splits the monolith into independently deployable services when teams and scale demand it.
- [Serverless](serverless.md) — removes server management entirely, opposite extreme from managing one server app yourself.
- [Single Source of Truth](../../principles/development.md#90-single-source-of-truth-ssot) — one codebase, one truth.
- [Layered](../application/layered.md) — typical in-process structure.
