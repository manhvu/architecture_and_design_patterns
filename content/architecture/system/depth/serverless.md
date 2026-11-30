# Serverless — Depth

> Main page: [serverless](../serverless.md).

## Basic Recap

Serverless systems run stateless code in provider-managed execution environments triggered by requests, events, or schedules. Durable state belongs in managed databases, queues, and object stores rather than function memory. Capacity can scale with demand and fall to zero, while billing follows consumption. The model reduces server operations but introduces provider limits, cold starts, and distributed configuration.

## Complex Scenario

A document-signing product accepts webhooks, renders signed PDFs, and notifies recipients through managed functions. Rendering is CPU-heavy, while webhook acknowledgement must be fast and reliable. A queue separates ingestion from rendering, and signed files live in object storage. A customer campaign is expected to produce a sharp burst after a quiet period.

```mermaid
flowchart LR
  Partners["Partner webhooks"] --> Gateway["Managed API gateway"]
  Gateway --> Ingest["Function: ingest webhook"]
  Ingest --> Queue[("Managed render queue")]
  Ingest --> Meta[("Signing metadata DB")]
  Queue --> Render["Function: render PDF"]
  Render --> Pool["Database connection proxy"]
  Pool --> Meta
  Render --> Files[("Signed document storage")]
  Files --> NotifyTrigger["Storage event trigger"]
  NotifyTrigger --> Notify["Function: notify recipient"]
  Notify --> Email["Managed email API"]
```

**Failure walkthrough.** Traffic rises tenfold after idle, so new webhook and renderer instances start together. Cold starts delay execution, queue retries multiply invocations, and hundreds of renderers open direct database connections until ingestion also fails. Mitigate by acknowledging only after durable queue storage, reserving finite renderer concurrency, reusing connections through a proxy, extending retry backoff beyond cold-start time, and keeping minimal warm capacity only for the latency-critical ingest path.

**Edge cases** — triggers may retry or arrive out of order, so rendering needs a deterministic signing-operation key and revision check. Concurrent completions require compare-and-swap metadata updates, and partial failure must leave retryable temporary files separate from the final signed object.

**Sketch** (illustrative pseudocode, not runnable):

```text
function ingest-webhook:
  timeout: 3s
  reserved_concurrency: 40
  minimum_warm_instances: 2
  writes: queue_message{idempotency_key, document_revision}
  response: accepted_only_after_queue_commit

function render-pdf:
  timeout: 90s
  memory: 2048MB
  reserved_concurrency: 25
  database: via_connection_proxy
  success: atomic_publish(final_object, revision)

queue render-queue:
  visibility_timeout: 120s
  delivery: at_least_once
  poison_policy: dead_letter_after_6_attempts
```

## Failure Modes / Trade-offs

- **Function pinball:** dozens of tiny synchronous functions add latency and make one business request difficult to trace. Group work by operational boundary, not by arbitrary code size.
- **Hidden state:** local caches or temporary files become required for correctness even though instances are ephemeral. Move durable workflow state to an explicit backend.
- **Unbounded elasticity:** functions scale faster than databases and partner APIs, shifting the outage downstream. Reserved concurrency is a backpressure tool as well as a cost control.
- **Economic trade-off:** idle and spiky workloads can be inexpensive, but sustained high utilization, egress, observability, and managed-service requests can exceed fleet costs.

**Cold-path review.** Measure initialization, dependency downloads, cold starts, and downstream connection setup separately; provisioned warmth cannot fix an oversized deployment package alone.

**Permission review.** Give ingest, render, and notify distinct identities and resource policies so a vulnerable parser cannot read unrelated documents or publish arbitrary events.

**Cost review.** Model invocation, duration, queue retention, storage, proxy, logs, and egress together under both burst and sustained-load assumptions.

- **Recovery trade-off:** short stateless runs simplify replacement, but workflow recovery still depends on durable checkpoints and idempotent external effects.
- **Portability trade-off:** ordinary language code may move easily while triggers, identity policies, queues, and observability remain deeply provider-specific.
- **Consistency trade-off:** queues and storage events create delays between signing and notification, so product status must reflect each completed stage.

### Constraint-based use / avoid

| Constraint | Recommendation |
|---|---|
| Small team with sparse, unpredictable event traffic | **Use** managed triggers and scale-to-zero to minimize operations and idle spend. |
| Hard p99 latency below cold-start variance | **Avoid** on-demand cold paths, or budget for warm capacity and verify with production-like tests. |
| Long-running jobs beyond provider execution limits | **Avoid** one function per job; use a worker or explicitly checkpointed workflow. |
| Strict data residency and portability requirements | **Use cautiously:** select regionally compliant services and isolate provider-specific APIs behind tested boundaries. |
| Fixed monthly budget with possible viral load | **Use** concurrency caps, queue backpressure, and cost alarms rather than relying on infinite autoscaling. |