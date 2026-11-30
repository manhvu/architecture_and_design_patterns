# Modular Monolith

## Intent

Keep a single deployable for operational simplicity while enforcing strict internal module boundaries so the system can evolve or split later.

## When It Helps

- The team is growing (roughly 8–30 developers) and stepping on each other's code.
- You suspect services will be needed eventually but the boundaries are not proven yet.
- You want independent development streams without paying for distributed operations today.

## Structure

```mermaid
flowchart TB
  Clients --> Gateway[Single Entry Point]
  Gateway --> A[Module: Orders]
  Gateway --> B[Module: Catalog]
  Gateway --> C[Module: Billing]
  A -.->|public API only| SharedKernel[Shared Kernel]
  B -.->|public API only| SharedKernel
  C -.->|public API only| SharedKernel
  A --> DB[(Shared DB, Schema per Module)]
  B --> DB
  C --> DB
```

**Deployment unit:** one artifact containing all modules, deployed together.
**Communication:** synchronous calls through each module's public API only — no reaching into another module's internals.
**Data ownership:** each module owns its tables or schema; other modules read them only via the owning module's API.

## Rules

1. Modules may depend only on another module's declared public API, never on its internals.
2. No shared mutable state between modules except through explicit APIs or events.
3. Each module owns its data — cross-module queries go through the owner, not direct table joins.
4. All modules version and deploy together; extraction to a service must not require rewriting callers.

## Illustrative Snippet

> Illustrative pseudocode — not runnable.

```text
# sketch: enforced module boundary
module orders:
  public: place_order(cart) -> order
  private: tables orders, order_lines

module billing:
  public: charge(order) -> receipt
  private: tables invoices, payments

# allowed:
billing.charge(orders.place_order(cart))

# forbidden:
billing.read_table(orders.order_lines)  # must call orders API
```

## Trade-offs

- Benefit: scales development — teams work in parallel inside clear boundaries without distributed-system overhead.
- Benefit: extraction is cheap later: a module with a clean API and owned data can become a service with minimal rewiring.
- Cost: boundary discipline needs tooling and reviews; without enforcement it decays back into a tangled monolith.
- Cost: runtime scaling is still all-or-nothing since every module ships in one process, and a faulty module can crash its neighbors.

## When to Use / When Not to Use

Use when:
- One team needing boundaries first without service ops overhead.
- Extraction-ready structure before splitting.

Avoid when:
- Capabilities needing independent scaling/deploys now — go Microservices.

## Anti-pattern / Failure Mode

- Misuse: Module boundaries only on paper, bypassed by direct DB access.
- Review signal: Cross-module imports with no fitness-function enforcement.
- See [depth](depth/modular-monolith.md) for failure walkthrough and edge cases.

## Related Patterns

- [Monolithic](monolithic.md) — the simpler starting point this pattern adds discipline to.
- [Microservices](microservices.md) — the natural next step once a module's boundary and load justify independent deployment.
- [CQRS + Event Sourcing](cqrs-event-sourcing.md) — can be applied inside one module to separate its reads from its writes.
- [Modular Monolith Orders](../../practice/modular-monolith-orders.md) — extraction-ready exercise.
- [Common Closure](../../principles/architecture.md#32-common-closure-principle-ccp) — co-locate what changes together.
