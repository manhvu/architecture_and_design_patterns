# Capstone: Concurrent Multi-Format Report Generator

## Track

Design-only

## Brief

A finance analytics product generates the same approved report definition as PDF, CSV, and HTML for hundreds of scheduled and interactive requests. The current workers share mutable report templates, so one request occasionally inherits another request's locale and filters. Repeated reports also rerun identical queries, and traffic spikes leave many workers rendering the same expensive result. Design a generation pipeline with one controlled lifecycle, interchangeable output formats, request-isolated definitions, and safe caching.

## Constraints

- The service runs eight worker threads per instance and three instances behind an existing job queue.
- Interactive previews must return a cache hit within 300 ms at p95; cache misses may take up to 20 seconds.
- A three-person team must add XML next quarter without changing query acquisition, caching, or delivery steps.
- Reports on the same `asOf` timestamp must use one immutable source snapshot, even when source rows change during rendering.
- The shared cache has a 2 GB memory budget, and a cache entry must never contain a partial or failed render.

## Required Patterns

- [Template Method](../patterns/behavioral/template-method.md) — **WHY:** cache lookup, snapshot acquisition, rendering, storage, and delivery form a fixed lifecycle whose invariant order should not be reimplemented by each format.
- [Strategy](../patterns/behavioral/strategy.md) — **WHY:** PDF, CSV, HTML, and future XML encoders are peer rendering algorithms selected per request while the lifecycle stays unchanged.
- [Prototype](../patterns/creational/prototype.md) — **WHY:** cloning an approved report definition gives each job an isolated configuration without rebuilding complex defaults or sharing mutable filters across workers.

## Workflow and Worked Outcome

Start with tenant `acme`, approved definition `monthly-close` version `7`, normalized filters `region=EU,status=posted`, locale `en-IE`, timezone `Europe/Dublin`, format `PDF`, and `asOf=2026-11-30T23:59:59Z`. The complete cache key is `sha256(tenant, name, version, normalizedFilters, locale, timezone, format, asOf)`, abbreviated below as `k-pdf`. Two requests for that key arrive concurrently on different instances, followed by an identical request after rendering completes.

**How to read this sequence:** each ReportPipeline is the Template Method skeleton and exclusively orders cloning, lookup, single-flight control, snapshot acquisition, rendering, sealing, caching, and delivery. The approved definition is the Prototype source, the registry selects a stateless format Strategy, and the shared single-flight coordinator elects one leader across all three instances. Both the source snapshot and completed artifact are sealed before downstream use.

```mermaid
sequenceDiagram
  participant ClientA
  participant ClientB
  participant Leader as ReportPipeline A<br/>Template Method
  participant Follower as ReportPipeline B<br/>Template Method
  participant Definition as Approved Definition<br/>Prototype source
  participant Registry as Renderer Registry
  participant Render as Format Strategies<br/>PDF CSV HTML future XML
  participant Cache as Shared Cache<br/>2 GB sealed entries
  participant Flight as Shared Single Flight<br/>one leader per key
  participant Snapshot as Snapshot Store
  participant Source as Source Rows

  ClientA->>Leader: generate monthly-close v7 PDF asOf=2026-11-30T23:59:59Z
  Leader->>Definition: clone for acme region=EU status=posted
  Definition-->>Leader: isolated clone
  Leader->>Leader: apply en-IE Europe/Dublin then freeze
  Leader->>Registry: forFormat PDF
  Registry-->>Leader: stateless PdfStrategy
  Leader->>Cache: getCompleteEntry k-pdf from full key tuple
  Cache-->>Leader: miss
  Leader->>Flight: acquire k-pdf leadership
  Flight-->>Leader: leader lease
  Leader->>Cache: recheck complete k-pdf entry
  Cache-->>Leader: miss
  Leader->>Snapshot: open consistent asOf=2026-11-30T23:59:59Z
  Snapshot-->>Leader: sealed snap-884
  Leader->>Source: query through snap-884 using frozen querySpec
  Source-->>Leader: posted EU rows total EUR1200
  ClientB->>Follower: same normalized monthly-close PDF request
  Follower->>Definition: clone approved definition and freeze request values
  Definition-->>Follower: independent clone
  Follower->>Cache: getCompleteEntry k-pdf
  Cache-->>Follower: miss
  Follower->>Flight: acquire k-pdf leadership
  Flight-->>Follower: follower waits for leader
  Source->>Source: live total changes to EUR1500 after snap-884
  Leader->>Render: PdfStrategy.render snap-884 rows and frozen definition
  Render-->>Leader: complete PDF still reports EUR1200
  Leader->>Leader: seal bytes with checksum and byte count
  Leader->>Cache: admit sealed artifact with size bounded LRU
  Cache-->>Leader: stored complete k-pdf entry
  Leader->>Snapshot: close snap-884
  Leader->>Flight: publish completion and release leadership
  Flight-->>Follower: completed artifact and checksum
  Leader-->>ClientA: deliver cache=miss elapsed=4.8s total=EUR1200
  Follower-->>ClientB: deliver identical artifact after leader completion
  ClientA->>Leader: repeat same normalized PDF request
  Leader->>Definition: clone and freeze same request values
  Definition-->>Leader: new isolated clone
  Leader->>Cache: getCompleteEntry k-pdf
  Cache-->>Leader: hit sealed artifact and checksum
  Leader-->>ClientA: deliver cache=hit elapsed=42ms no snapshot opened
  opt CSV strategy failure on another key
    ClientA->>Leader: generate same report as CSV
    Leader->>Definition: clone and freeze CSV request
    Definition-->>Leader: isolated CSV clone
    Leader->>Cache: lookup k-csv built from full key tuple
    Cache-->>Leader: miss
    Leader->>Flight: acquire k-csv leadership
    Flight-->>Leader: leader lease
    Leader->>Snapshot: open consistent asOf=2026-11-30T23:59:59Z
    Snapshot-->>Leader: sealed snap-885
    Leader->>Render: CsvStrategy.render snapshot rows
    Render-->>Leader: encoding failure
    Leader->>Snapshot: close snap-885
    Leader->>Flight: propagate failure and release leadership
    Leader-->>ClientA: render failed without artifact delivery
    Note over Cache: no partial or failed CSV entry is written
  end
```

**Text equivalent, normal path:**

1. Each job clones the approved definition, applies only its own filters and presentation values, and freezes the clone. The registry chooses `PdfStrategy`, but that strategy receives control only at the render hook.
2. The pipeline computes the full key and checks for a complete entry. On the miss, request A becomes the shared leader and rechecks the cache, while request B waits on the same key instead of querying or rendering.
3. The leader opens sealed snapshot `snap-884`, queries it, and passes only those rows plus the frozen definition to the renderer. A later live-row change to `EUR 1,500` cannot alter this job's `EUR 1,200` result.
4. The Template Method seals the complete PDF with a checksum and byte count before cache admission. It closes the snapshot, completes the single-flight waiters, and delivers identical bytes to A and B.
5. A later identical request uses a new isolated clone but finds the sealed entry and returns it in `42 ms`, without acquiring leadership, opening a snapshot, or invoking a renderer.

**Failure and alternative behavior:** a CSV encoding exception follows the same Template Method lifecycle but closes `snap-885`, releases leadership with a failure, and delivers no artifact. It writes neither a partial cache value nor a failed entry, so a later request can acquire leadership and retry cleanly. Cache admission is size-bounded LRU: inserting a sealed artifact evicts least-recently-used sealed entries until the shared cache fits within `2 GB`, and an artifact larger than the `64 MB` per-entry admission limit is delivered without caching.

**Worked outcome:** the initial miss takes `4.8 s`, within the `20 s` miss allowance. B performs no duplicate query or render and receives the same checksum as A. The subsequent hit takes `42 ms`, within the `300 ms` interactive budget. Both PDF results remain at `EUR 1,200` because all query and render input comes from `snap-884`, despite the live source changing during rendering. The failed CSV job leaves no cache entry and closes its snapshot.

**Constraint-to-rubric evidence:**

| Constraint or decision | Observable evidence |
| --- | --- |
| One controlled lifecycle and interchangeable formats | ReportPipeline, not PDF or CSV code, orders every step from lookup through delivery. The registry supplies `PdfStrategy` or `CsvStrategy`, and future XML adds only a stateless Strategy and registration. This satisfies **Fixed lifecycle** and **Format substitution**. |
| Request-isolated definitions | A, B, the cache hit, and the failed CSV job each receive and freeze a separate Prototype clone, so locale and filters cannot leak across the eight threads per instance. This satisfies **Request isolation**. |
| Complete and correctly keyed cache entries | The digest covers tenant, version, normalized filters, locale, timezone, format, and `asOf`. Only checksummed completed artifacts are admitted, and the CSV failure writes nothing, satisfying **Cache correctness**. |
| Immutable `asOf` input | `snap-884` continues to return `EUR 1,200` after the live total becomes `EUR 1,500`. Success closes it and failure closes `snap-885`, satisfying **Snapshot consistency**. |
| Controlled concurrency and 2 GB budget | The shared coordinator elects one leader across all three instances and wakes followers with the completed artifact. Size-bounded LRU plus the `64 MB` admission limit enforces the memory budget, satisfying **Concurrency and budget**. |
| Interactive and miss latency | The `42 ms` hit and `4.8 s` miss are observable latency evidence, and the hit path performs no query or render. |

## Solution Sketch

> Illustrative pseudocode — not runnable.

```text
approvedDefinition = ReportDefinition(
  name = "monthly-close", version = 7,
  querySpec = validatedQuerySpec, defaults = sharedImmutableDefaults
)

onQueueMessage(message):
  definition = approvedDefinition.clone()
  definition.setRequestValues(message.filters, message.locale, message.timezone)
  definition.freeze()                 # this worker alone owns the clone
  renderer = RendererRegistry.forFormat(message.format)
  ReportPipeline(renderer, cache, snapshotStore).run(definition, message.asOf)

ReportPipeline.run(definition, asOf):
  key = sha256(tenantId, name, version, normalizedFilters,
               locale, timezone, format, asOf)
  hit = cache.getCompleteEntry(key)
  if hit exists: deliver(hit); return CacheHit

  return singleFlight(key):            # one render; peers await its result
    recheck cache after acquiring key leadership
    snapshot = snapshotStore.openConsistentSnapshot(asOf)
    data = query(snapshot, definition.querySpec)
    artifact = renderer.render(data, definition)  # Strategy hook
    completed = artifact.sealWithChecksum()
    cache.putIfWithinBudget(key, completed, ttlFor(format))
    deliver(completed)
    close(snapshot)
  on error: close(snapshot); publish no cache entry; propagate failure

workers never mutate approvedDefinition, renderer instances, or cache values
```

## Rubric

- **Fixed lifecycle:** Passes if the template explicitly orders lookup, single-flight control, snapshot acquisition, rendering, sealing, caching, and delivery; fails if format code can skip or reorder those steps.
- **Format substitution:** Passes if one registry chooses a stateless rendering strategy and adding XML requires only a new strategy plus registration.
- **Request isolation:** Passes if every job clones the approved definition, applies request values only to that clone, and freezes it before concurrent use.
- **Cache correctness:** Passes if the key includes tenant, definition version, normalized filters, locale, timezone, format, and `asOf`, and only sealed successful artifacts are cached.
- **Snapshot consistency:** Passes if all query and render inputs for a job come from the same `asOf` snapshot and the sketch closes that snapshot on success and failure.
- **Concurrency and budget:** Passes if one leader renders each missing key, followers wait or receive the completed artifact, and the design names an eviction or admission rule for the 2 GB limit.
