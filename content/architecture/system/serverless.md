# Serverless

## Intent

Run code and backends without managing servers: ephemeral functions and managed services scale to demand — including to zero — and you pay per use.

## When It Helps

- Traffic is bursty or unpredictable and idle servers would waste money.
- A small team wants to ship without operating runtimes, clusters, or OS patching.
- Workloads are event-triggered tasks (webhooks, file processing, scheduled jobs) rather than long-lived connections.

## Structure

**How to read this topology:** managed triggers invoke independently deployed, stateless functions. Functions may write only through their declared managed-service contracts; instance memory and local disk are never ownership boundaries. The queue, not a caller, controls receipt-work delivery and retry.

```mermaid
flowchart LR
  Clients["Clients"] -->|HTTP trigger| Edge["Managed gateway and CDN"]
  Edge -->|order invocation| Place["Function place-order<br/>independent deployment"]
  Edge -->|catalog invocation| Catalog["Function get-catalog<br/>independent deployment"]
  Place -->|durable order writes| DB[("Managed orders DB")]
  Place -->|accepted work only| Queue[("Managed receipt queue")]
  Queue -->|at-least-once trigger| Receipt["Function send-receipt"]
  Catalog -->|read-only query contract| DB
  Receipt -->|delivery record writes| DeliveryDB[("Managed delivery store")]
```

- **Deployment unit:** each function and its trigger, identity, concurrency, and managed-backend configuration deploy as one operational unit.
- **Communication:** gateways, queues, timers, and storage events invoke functions; outbound calls use managed APIs with explicit timeouts and idempotency.
- **Data ownership:** durable records belong to named managed backends and workflows. Function instances own no cross-invocation state, even when a provider reuses a warm sandbox.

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

## Basic Recap

Provider-managed execution shifts server provisioning into trigger and concurrency configuration, not into an absence of capacity design. Durable workflow state and idempotency evidence must outlive every invocation. The economic benefit is strongest when elasticity matches demand; the operational risk appears when instant function scale meets slower databases, partner quotas, cold initialization, and provider billing limits.

## Complex Scenario

A document-signing product accepts webhooks, renders signed PDFs, and notifies recipients through managed functions. After a quiet period, partner webhook `W-17` for document `D-9` revision `4` arrives at the start of a tenfold campaign burst. Ingestion must acknowledge quickly, rendering is CPU-heavy, and the metadata database supports far fewer concurrent connections than the provider could create renderer instances.

### Topology and ownership

**How to read this topology:** ingest owns webhook metadata and may acknowledge only after queue persistence. Render owns signed-object production but reaches metadata through a bounded connection proxy. Notification owns delivery records and email calls. All three functions deploy independently, while the queue, database, object store, and delivery store own their respective durable state.

```mermaid
flowchart LR
  Partners["Partner webhooks"] -->|HTTP trigger W-17| Gateway["Managed API gateway"]
  Gateway -->|invoke with bounded warm capacity| Ingest["Function ingest webhook"]
  Ingest -->|durable render request| Queue[("Managed render queue")]
  Ingest -->|exclusive webhook metadata writes| Meta[("Signing metadata DB")]
  Queue -->|at-least-once invocation| Render["Function render PDF<br/>maximum concurrency 25"]
  Render -->|bounded pooled connections| Pool["Database connection proxy"]
  Pool -->|render status updates| Meta
  Render -->|temporary and final object writes| Files[("Signed document storage")]
  Files -->|storage event trigger| NotifyTrigger["Managed notification trigger"]
  NotifyTrigger --> Notify["Function notify recipient"]
  Notify -->|idempotent delivery request| Email["Managed email API"]
  Notify -->|exclusive delivery writes| DeliveryDB[("Notification delivery store")]
  Queue -->|poison message after six attempts| DLQ[("Render dead-letter queue")]
```

### Timed cold-start and concurrency walkthrough

**How to read this sequence:** labels `1` through `7` match the narrative. Durable queue admission decides the webhook response, while the renderer concurrency branch applies backpressure before the database is overwhelmed.

```mermaid
sequenceDiagram
  participant P as Partner
  participant G as Managed Gateway
  participant I as Ingest Function
  participant Q as Render Queue
  participant R as Render Function
  participant C as Connection Proxy
  participant D as Signing Metadata DB
  participant F as Document Storage
  participant O as Operations

  P->>G: 1. 12:00 webhook W-17 D-9 revision 4
  G->>I: Cold invocation after idle period
  Note over I: Initialization and dependency setup add 700 ms
  I->>Q: 2. Enqueue W-17 with idempotency key and revision
  alt Queue commit succeeds
    Q-->>I: Persisted
    I-->>P: 202 Accepted
  else Queue unavailable
    Q--xI: No durable receipt
    I-->>P: 503 Retry same W-17
  end
  Note over Q,R: Tenfold burst starts cold renderer instances
  Q->>R: 3. Deliver W-17 with visibility timeout 120 s
  alt Fewer than 25 renderers active
    R->>C: 4. Acquire bounded pooled connection
    C->>D: Reuse existing database connection
    R->>F: 5. Write temporary PDF then publish final revision 4
    F-->>R: Final object committed
    R->>D: 6. Compare-and-swap revision 3 to 4 as signed
    D-->>R: Revision updated
    R-->>Q: Acknowledge W-17
  else Renderer cap reached
    Q--xR: Concurrency throttle before invocation
    Note over Q: Message remains queued for backoff retry
  end
  O->>G: 7. Keep two warm ingest instances and renderer cap 25
  Note over O,R: Queue absorbs demand beyond database capacity
```

1. **Measure the cold input path.** At 12:00, `W-17` starts a cold ingest instance and incurs 700 ms of initialization. Warm capacity is reserved for this latency-sensitive path, not assumed for every function.
2. **Acknowledge only durable acceptance.** If the queue stores `W-17` with its idempotency key and revision, the partner receives `202`. If storage fails, it receives `503` and retries the same webhook ID rather than guessing whether work exists.
3. **Detach burst arrival from execution.** The queue delivers with a 120 s visibility timeout while new renderers cold-start. Its backlog is an explicit scaling signal, not a reason to invoke unlimited concurrent renderers.
4. **Bound the scarce dependency.** Below the cap, the renderer borrows a pooled connection instead of creating a new database connection per invocation. At 25 active renderers, throttling occurs before execution and the message remains queued for backoff retry.
5. **Separate temporary from final output.** Rendering writes a temporary object and publishes final revision `4` only after success. Temporary files are retryable artifacts and are never exposed as signed documents.
6. **Resolve concurrent completion.** The metadata pointer changes from revision `3` to `4` with compare-and-swap before queue acknowledgment. A stale renderer cannot overwrite a newer revision, and redelivery repeats the same deterministic operation.
7. **Scale to downstream capacity.** Operations keeps two warm ingest instances and limits rendering to 25 concurrent executions. The queue delays excess work while protecting metadata connections; reducing cold starts alone would not make unbounded concurrency safe.

**Worked outcome:** the partner can distinguish accepted `W-17` from one requiring retry, and an accepted document eventually exposes signed revision `4` exactly once in metadata. During saturation, queue age rises instead of database connections, and ingest remains responsive through its small warm reserve. The visible cost is delayed rendering under backpressure plus storage, proxy, queue, and warm-capacity charges.

**Edge cases:** queue and storage triggers may retry or arrive out of order, so every effect uses `W-17`, document revision, and deterministic object keys. Queue visibility must exceed the 90 s render timeout, including expected cold-start margin. Object publication and metadata compare-and-swap are not one transaction; retries must clean or safely overwrite orphaned temporary objects. A stale revision is acknowledged without replacing newer state, while poison messages move to a dead-letter queue with their operation key and failure history.

**Sketch** (illustrative pseudocode, not runnable):

```text
function ingest-webhook:
  timeout: 3s
  reserved_concurrency: 40
  minimum_warm_instances: 2
  cold_start_metric: initialization_duration
  writes: queue_message{idempotency_key: W-17, document_revision: 4}
  response: accepted_only_after_queue_commit
  on_queue_failure: retryable_503(same_webhook_id)

function render-pdf:
  timeout: 90s
  memory: 2048MB
  reserved_concurrency: 25
  database: via_connection_proxy
  object_key: deterministic(document_id, revision, operation_key)
  success:
    publish_final_object()
    compare_and_swap_metadata(expected_revision = 3, signed_revision = 4)
  stale_revision: acknowledge_without_overwrite

queue render-queue:
  visibility_timeout: 120s
  delivery: at_least_once
  retry: exponential_backoff_with_jitter
  poison_policy: dead_letter_after_6_attempts
  scale_signal: oldest_message_age and database_capacity

function notify-recipient:
  idempotency_key: W-17 + recipient_id
  owns: notification_delivery_store
```

## Trade-offs

- Benefit: near-effortless scaling — concurrency rises with demand and drops to zero cost when idle, with no capacity planning.
- Benefit: minimal operations — patching, availability zones, and runtime hardening shift to the provider.
- Cost: cold starts, timeouts, and runtime limits constrain long-running or latency-sensitive work.
- Cost: provider coupling and cost surprises — egress, invocations, and managed-service bills need monitoring, and deep provider features are hard to port.

## When to Use / When Not to Use

Use when:
- Measured demand has enough idle time or burstiness that scale-to-zero offsets per-request, warm-capacity, proxy, observability, and egress costs.
- Work fits provider duration and memory limits, can be checkpointed, and has a managed backend whose connection and throughput limits are protected by queues and concurrency caps.
- The team accepts provider-specific triggers, identity, deployment tooling, and recovery procedures in exchange for avoiding fleet operations.

Avoid when:
- A worker fleet or container service is cheaper at sustained utilization, or jobs exceed execution limits without a natural checkpoint boundary.
- A strict tail-latency budget cannot tolerate measured cold-start variance and the required warm capacity removes the economic benefit.
- Portability, residency, networking, or local debugging requirements conflict with the provider's trigger and managed-service model; compare a portable container before committing the workflow.

## Anti-pattern / Failure Mode

- **Misuse:** decomposing one request into many synchronous functions while relying on invocation memory for workflow state.
- **Review signal:** retried triggers lack stable idempotency keys or function concurrency has no relationship to downstream capacity.

## Failure Modes / Trade-offs

- **Function pinball:** tiny synchronous functions compound cold starts and hide one business trace. Group code by scaling and ownership boundary, and move deferrable reactions behind durable events.
- **Ephemeral-state assumptions:** warm sandboxes make accidental local caches appear reliable until replacement. Store checkpoints, idempotency evidence, and final artifacts in explicit backends.
- **Cold-path surprises:** provisioned warmth cannot repair oversized packages, slow initialization, or connection setup. Measure those phases separately under production-like bursts.
- **Elastic overload:** functions can scale beyond database and partner limits. Reserved concurrency, pooled connections, queue-age alerts, and bounded retries provide backpressure and cost control together.
- **Partial workflow completion:** object storage, metadata, and email do not commit atomically. Model each stage, make replay safe, and expose pending rather than fabricated completion.
- **Provider and cost lock-in:** language code may be portable while triggers, permissions, observability, and recovery are not. Model burst and sustained bills including proxies, logs, retention, and egress, and isolate provider APIs where migration is a real requirement.
- **Excess privilege:** one shared function identity lets a vulnerable parser reach unrelated documents and topics. Give ingest, render, and notify separate policies and audit their trigger permissions.

### Constraint-based use / avoid

| Constraint | Recommendation |
|---|---|
| Small team with sparse, unpredictable event traffic | **Use** managed triggers and scale-to-zero to minimize operations and idle spend. |
| Hard p99 latency below cold-start variance | **Avoid** on-demand cold paths, or budget for warm capacity and verify with production-like tests. |
| Long-running jobs beyond provider execution limits | **Avoid** one function per job; use a worker or explicitly checkpointed workflow. |
| Strict data residency and portability requirements | **Use cautiously:** select regionally compliant services and isolate provider-specific APIs behind tested boundaries. |
| Fixed monthly budget with possible viral load | **Use** concurrency caps, queue backpressure, and cost alarms rather than relying on infinite autoscaling. |

## Related Patterns

- [Event-Driven](event-driven.md) — serverless functions are usually triggered by events from queues, streams, or storage.
- [Microservices](microservices.md) — functions can serve as the smallest deployable unit, but without long-lived service processes.
- [Monolithic](monolithic.md) — the opposite starting point: one always-on process you manage yourself versus zero-managed ephemeral units.
- [Bounded Resource](../../principles/performance.md#58-bounded-resource-principle) — configure timeouts and concurrency.
- [Multi-Tenant SaaS](../../practice/multi-tenant-saas.md) — elastic bursts per tenant.