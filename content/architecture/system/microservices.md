# Microservices

## Intent

Decompose the system into small services that each own one capability and its data, and that build, deploy, and scale independently.

## When It Helps

- Multiple autonomous teams need to ship without blocking each other.
- Different parts of the system have very different scaling or availability needs.
- The domain has stable, well-understood bounded contexts worth isolating.

## Structure

```mermaid
flowchart LR
  Clients --> GW[API Gateway]
  GW --> S1[Service: Orders]
  GW --> S2[Service: Catalog]
  GW --> S3[Service: Billing]
  S1 --> DB1[(Orders DB)]
  S2 --> DB2[(Catalog DB)]
  S3 --> DB3[(Billing DB)]
  S1 <-->|sync API or async events| S3
```

**Deployment unit:** each service is its own artifact, pipeline, and runtime (container set or serverless unit).
**Communication:** synchronous calls (HTTP/gRPC) for queries plus asynchronous events for state changes; no shared in-process calls.
**Data ownership:** strict per-service databases — services never share tables, only APIs or events.

## Rules

1. Each service owns its data exclusively; access from outside happens only through its API or published events.
2. Services deploy independently — a deploy of one must never require a lockstep deploy of another.
3. Prefer backward-compatible API evolution over coordinated breaking changes.
4. Each service carries its own health checks, dashboards, and runbooks; there is no single shared runtime to hide behind.

## Illustrative Snippet

> Illustrative pseudocode — not runnable.

```text
# sketch: per-service deploy + owned data
service orders:
  deploy: orders:v42 (3 replicas, scales on queue depth)
  db: orders_db (owned, no external access)
  publishes: order.placed

service billing:
  deploy: billing:v17 (2 replicas, scales on CPU)
  db: billing_db (owned)
  subscribes: order.placed -> charge()

# forbidden: billing querying orders_db directly
```

## Trade-offs

- Benefit: independent scaling and deployment — hot services scale alone and teams release on their own cadence.
- Benefit: fault and technology isolation — one service can fail or adopt a new stack without forcing the whole system along.
- Cost: distributed operations — service discovery, versioning, retries, tracing, and many pipelines multiply operational load.
- Cost: data consistency gets harder — cross-service transactions become sagas or eventual consistency instead of one database commit.

## When to Use / When Not to Use

Use when:
- Capabilities needing independent scaling, deploys, and data ownership.

Avoid when:
- One team with uniform scale — Modular Monolith is cheaper.

## Anti-pattern / Failure Mode

- Misuse: Shared database across services with distributed transactions everywhere.
- Review signal: Chatty synchronous calls recreating the monolith over the network.
- See [depth](depth/microservices.md) for failure walkthrough and edge cases.

## Related Patterns

- [Modular Monolith](modular-monolith.md) — prefer it first when boundaries are uncertain; it is cheaper to run than services.
- [Event-Driven](event-driven.md) — the common way microservices stay decoupled, reacting to events instead of chaining calls.
- [SOA](soa.md) — an earlier, coarser-grained take on reusable services, often with a central bus instead of independent services.
- [You Build It, You Run It](../../principles/development.md#91-you-build-it-you-run-it) — ownership per service.
- [Event-Driven Payments](../../practice/event-driven-payments.md) — duplicate-safe processing across services.
