# SOA (Service-Oriented Architecture)

## Intent

Expose stable business capabilities as larger, reusable enterprise services shared across many applications, often mediated by a central integration layer.

## When It Helps

- A large enterprise must reuse the same capabilities (identity, payments, customer records) across many applications.
- Central governance, auditing, or protocol translation is required between systems.
- Integrations outnumber greenfield builds: connecting existing systems matters more than shipping new ones.

## Structure

```mermaid
flowchart LR
  AppA[App: Web Store] --> ESB[Enterprise Service Bus]
  AppB[App: Call Center] --> ESB
  AppC[App: Partner Portal] --> ESB
  ESB --> S1[Service: Customer]
  ESB --> S2[Service: Payments]
  ESB --> S3[Service: Inventory]
  S1 --> DB1[(Customer DB)]
  S2 --> DB2[(Payments DB)]
  S3 --> DB3[(Inventory DB)]
```

**Deployment unit:** coarse-grained services plus the central bus/gateway, each operated by a platform or service team.
**Communication:** through the central bus or managed gateway — routing, transformation, and policy enforcement happen in the middle rather than point-to-point.
**Data ownership:** each enterprise service owns its canonical data (one customer record, one payments ledger) shared by all consuming apps.

## Rules

1. Consumers integrate through published service contracts via the bus, never by direct database access to a service's store.
2. Canonical data models are owned by their service; the bus translates formats but does not own business truth.
3. Service contracts change slowly and with central versioning — reuse stability beats per-team velocity.
4. Cross-cutting concerns (auth, auditing, rate limits) live in the bus/gateway layer, applied uniformly.

## Illustrative Snippet

> Illustrative pseudocode — not runnable.

```text
# sketch: central bus routing + contract
service customer (v3, canonical):
  contract: get_customer(id) -> {id, name, tier}
  db: customer_master (owned)

bus route:
  from: call-center-app.getCustomer
  translate: legacy-xml -> customer-v3-json
  policy: require(authenticated) + audit(log)
  to: service customer.get_customer
```

## Trade-offs

- Benefit: reuse and consistency — one governed customer or payments service serves every channel with uniform rules and audit trails.
- Benefit: integration leverage — the bus absorbs protocol and format differences so legacy and modern apps can interoperate.
- Cost: the bus becomes a bottleneck and single point of governance friction — changes queue behind central teams and routing logic.
- Cost: coarse services plus central mediation add latency and upgrade risk; scaling means scaling shared infrastructure everyone depends on.

## When to Use / When Not to Use

Use when:
- Enterprise reuse across business units with governed shared services.

Avoid when:
- Small org or fast-moving product where ESB governance slows delivery.

## Anti-pattern / Failure Mode

- Misuse: Central ESB becoming a bottleneck and single point of failure.
- Review signal: Coarse services versioned without compatibility guarantees.
- See [depth](depth/soa.md) for failure walkthrough and edge cases.

## Related Patterns

- [Microservices](microservices.md) — finer-grained, team-owned services with decentralized governance instead of a central bus.
- [Modular Monolith](modular-monolith.md) — a cheaper alternative when reuse is needed inside one organization without enterprise-wide integration.
- [Event-Driven](event-driven.md) — can replace request/reply bus flows with async events where consumers do not need an immediate answer.
- [Backward Compatibility](../../principles/api.md#80-backward-compatibility) — version shared contracts.
- [API Consistency](../../principles/api.md#82-api-consistency-principle) — uniform service surface.
