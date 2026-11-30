# Serverless

## Intent

Run code and backends without managing servers: ephemeral functions and managed services scale to demand — including to zero — and you pay per use.

## When It Helps

- Traffic is bursty or unpredictable and idle servers would waste money.
- A small team wants to ship without operating runtimes, clusters, or OS patching.
- Workloads are event-triggered tasks (webhooks, file processing, scheduled jobs) rather than long-lived connections.

## Structure

```mermaid
flowchart LR
  Clients --> Edge[Managed Gateway / CDN]
  Edge --> F1[Function: place-order]
  Edge --> F2[Function: get-catalog]
  F1 --> BaaS1[(Managed DB)]
  F1 -->|emits| Queue[(Managed Queue)]
  Queue --> F3[Function: send-receipt]
  F2 --> BaaS1
```

**Deployment unit:** individual functions (plus managed-backend configuration) deployed per function, not per server fleet.
**Communication:** inbound via managed triggers (HTTP gateway, queue, timer, storage event); outbound via managed service APIs.
**Data ownership:** state lives in managed backends (database, object store, queue) — functions themselves are stateless and own no durable data.

## Rules

1. Functions must be stateless — persist everything to a managed backend, never to local disk or memory across invocations.
2. Keep functions small and single-purpose so cold starts stay short and permissions stay narrow.
3. Design for retries and timeouts: every trigger may fire twice and every run has a maximum duration.
4. Put shared logic in versioned layers or packages, not copy-pasted across dozens of functions.

## Illustrative Snippet

> Illustrative pseudocode — not runnable.

```text
# sketch: function + trigger config, no servers
function place-order:
  trigger: http POST /orders (via managed gateway)
  timeout: 10s, memory: 512MB, concurrency: 100
  env: ORDERS_TABLE (managed db reference)
  steps:
    - validate(request) -> save(ORDERS_TABLE) -> enqueue(receipt-queue)

function send-receipt:
  trigger: receipt-queue message
  steps:
    - load(order) -> send_email()  # idempotent on order_id
```

## Trade-offs

- Benefit: near-effortless scaling — concurrency rises with demand and drops to zero cost when idle, with no capacity planning.
- Benefit: minimal operations — patching, availability zones, and runtime hardening shift to the provider.
- Cost: cold starts, timeouts, and runtime limits constrain long-running or latency-sensitive work.
- Cost: provider coupling and cost surprises — egress, invocations, and managed-service bills need monitoring, and deep provider features are hard to port.

## When to Use / When Not to Use

Use when:
- Spiky workloads with minimal ops, event-triggered functions plus managed backends.

Avoid when:
- Long-running, stateful, or latency-critical paths with sustained load.

## Anti-pattern / Failure Mode

- Misuse: Functions chained into a distributed monolith with hidden latency.
- Review signal: No idempotency on retried invocations causing duplicates.
- See [depth](depth/serverless.md) for failure walkthrough and edge cases.

## Related Patterns

- [Event-Driven](event-driven.md) — serverless functions are usually triggered by events from queues, streams, or storage.
- [Microservices](microservices.md) — functions can serve as the smallest deployable unit, but without long-lived service processes.
- [Monolithic](monolithic.md) — the opposite starting point: one always-on process you manage yourself versus zero-managed ephemeral units.
- [Bounded Resource](../../principles/performance.md#58-bounded-resource-principle) — configure timeouts and concurrency.
- [Multi-Tenant SaaS](../../practice/multi-tenant-saas.md) — elastic bursts per tenant.
