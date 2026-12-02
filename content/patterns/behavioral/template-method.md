# Template Method

## Intent

Define an algorithm's invariant skeleton in a base operation and let subclasses supply only designated primitive steps or hooks without changing step order, cleanup, or result semantics.

## Motivation

Monthly reports all start with a query, then format the result as CSV or PDF, and finally save the file. Copying fetch-format-save into each exporter lets one variant skip validation or save before formatting, so the same request can produce inconsistent files. Template Method keeps `export()` and its ordering in the base class while subclasses implement only `format()`. A new format therefore reuses the audited fetch and save path, and a formatting failure follows the same no-save failure behavior in every variant.

## Structure

**How to read this diagram:** callers enter only the base template. The base owns fixed steps and their sequence, calls the narrow formatting hook at one point, and concrete subclasses fulfill that hook rather than replacing the skeleton.

```mermaid
flowchart LR
  Caller["Report runner<br/>caller"] -->|invokes export| Base["ReportExporter<br/>abstract base"]
  Base -->|owns fixed order and cleanup| Fixed["fetch then save<br/>fixed steps"]
  Base -->|delegates only varying step| Hook["format<br/>primitive hook"]
  CSV["CsvExporter<br/>concrete subclass"] -->|implements format| Hook
  PDF["PdfExporter<br/>concrete subclass"] -->|implements format| Hook
```

- **Caller (`Report runner`)** — invokes the complete template instead of manually assembling primitive steps.
- **Abstract base (`ReportExporter`)** — owns `export()`, fixed validation/fetch/save steps, hook order, failure handling, and resource cleanup.
- **Primitive hook (`format`)** — defines the narrow input, output, and error contract subclasses may vary.
- **Concrete subclasses (`CsvExporter`, `PdfExporter`)** — implement formatting only; they cannot skip saving rules or reorder the public workflow.

## Consequences

- **Benefit:** invariant sequencing and cleanup are written once, so every connector inherits the same checkpoint and failure boundaries while tests can focus on its small hooks.
- **Cost:** subclasses depend on base-class contracts, and a change to hook timing or required fields can affect every implementation even when its own code is unchanged.
- **Boundary condition:** the pattern fits only when the sequence is genuinely invariant. A variant that needs extra stages, parallel execution, or a different failure workflow should use composition or separate strategies rather than override the entire template.

## Basic Recap

Template Method is an **inversion of step ownership**: the base calls the subclass at approved extension points, not the reverse. The public operation is the invariant, while hooks are deliberately narrow and documented with preconditions, outputs, and cleanup expectations. A default hook is optional only when skipping it has a meaningful safe result. Strategy is preferable when the whole step must be selected at runtime or variants no longer share the same skeleton.

## Complex Scenario

A data synchronization framework defines `runSync` as acquire resources, open checkpoint, extract, transform, load, finalize, and release. Vendor integrations implement extraction and optional transformation, while the base template consistently handles telemetry, checkpoint progression, and resource cleanup. A failed load can resume from the last durable checkpoint without rerunning an entire day of extraction. New connectors override a small set of documented steps instead of copying the synchronization loop.

**Scenario handoff:** `ReportExporter` becomes `SyncTemplate`, `format` splits into required `extract` and optional `transform` hooks, and `CsvExporter` becomes `VendorConnector`. Fetch/save become checkpoint and idempotent-load coordination. The constraint that changes is durability: ordering must guarantee that a checkpoint never advances before data is confirmed loaded and that resources are released on both success and failure.

### Worked skeleton, hook, and failure trace

Start with `syncKey=vendor-a`, checkpoint `0`, and extraction returning `[r1, r2]`. The vendor hook uppercases both records, and the idempotent load uses checkpoint token `cp-0` plus record keys.

**How to read this diagram:** every call above an alternative is part of the fixed skeleton, including both hook calls. Both outcomes end with the same cleanup step, but only a durable load receipt permits checkpoint advancement and successful finalization.

```mermaid
sequenceDiagram
  autonumber
  participant Runner
  participant Sync as SyncTemplate<br/>abstract base
  participant Connector as VendorConnector<br/>concrete hooks
  participant Store as Destination
  participant Checkpoints
  participant Resources

  Runner->>Sync: runSync(syncKey=vendor-a)
  Sync->>Resources: acquire()
  Sync->>Checkpoints: load(vendor-a)
  Checkpoints-->>Sync: checkpoint=0 token=cp-0
  Sync->>Connector: extract(checkpoint=0)
  Connector-->>Sync: batch=[r1, r2]
  Sync->>Connector: transform(batch)
  Connector-->>Sync: prepared=[R1, R2]
  alt Durable load confirmed
    Sync->>Store: loadIdempotently(prepared, token=cp-0, keys=[r1, r2])
    Store-->>Sync: receipt(durable=true, count=2)
    Sync->>Checkpoints: advanceAfter(receipt, from=0, to=2)
    Sync->>Resources: release()
    Sync-->>Runner: finalized=2 checkpoint=2 cleanup=done
  else Load fails or outcome is ambiguous
    Sync->>Store: loadIdempotently(prepared, token=cp-0, keys=[r1, r2])
    Store--xSync: no confirmed durable receipt
    Sync->>Resources: release()
    Sync-->>Runner: failure checkpoint=0 cleanup=done retryAllowed=true
  end
```

1. The base acquires resources and loads checkpoint `0`; the connector cannot reorder or bypass those steps.
2. Fixed orchestration calls `extract`, receives `[r1, r2]`, and then calls `transform`, which returns `[R1, R2]`. The base, not the hook, decides where transformation occurs.
3. On the success path, the destination confirms two durable records under stable idempotency keys. Only then does the base advance the checkpoint to `2`, finalize success, and release resources.
4. On the failure path, no durable receipt means checkpoint `0` remains unchanged and no successful finalization is reported. The same cleanup still runs, and the caller receives an explicit retryable or ambiguous failure.
5. Retrying uses the same record keys and checkpoint token so an ambiguous first load can merge rather than duplicate records. Cleanup is observable in both outcomes, but cleanup alone never proves the load succeeded.

### Edge cases

- **Partial failure:** a checkpoint written before data is durably loaded can skip records after a crash, so checkpoint advancement belongs after confirmed load and inside a well-defined consistency boundary.
- **Retries:** a retry may repeat an ambiguous load, making idempotent merge keys necessary even if the template itself runs the same sequence.
- **Ordering:** optional hooks such as schema validation must run at a fixed, documented point; letting subclasses reorder finalization can bypass cleanup.
- **Hook failure:** extraction or transformation can fail before a load attempt. The template should return the failure without advancing checkpoint or finalizing, while still releasing resources.
- **Reentrancy:** a hook that calls `runSync` again can duplicate work or exhaust resources unless nested invocation is forbidden or explicitly supported.

Prefer narrow hooks over allowing every step to be replaced. A template that no longer guarantees its invariant sequence offers little value.

**Sketch** (illustrative pseudocode, not runnable):

```text
SyncTemplate.runSync(syncKey):
    resources = acquireResources()
    try:
        checkpoint = checkpoints.load(syncKey)
        batch = extract(checkpoint)             # required primitive
        prepared = transform(batch)             # optional hook at fixed point
        receipt = loadIdempotently(
            prepared,
            checkpoint.token,
            stableRecordKeys(batch)
        )
        if not receipt.durable:
            return Failure(retryAllowed = true, checkpoint = checkpoint)
        checkpoints.advanceAfter(receipt)
        finalizeSuccess(receipt)
        return Success(receipt, checkpoint = receipt.checkpoint)
    finally:
        releaseResources(resources)

VendorConnector.transform(batch):
    return uppercase(batch)

Connector.transform(batch):
    return batch  # safe default, deliberately optional
```

## When to Use / When Not to Use

Use when:
- Several variants share the same step order and differ in one or two well-specified operations.
- A framework must enforce validation, checkpointing, finalization, and cleanup while integrations plug in narrow details.
- Hook contracts can state required inputs, outputs, error behavior, and resource ownership without exposing unrelated base internals.

Avoid when:
- Variants need different step orders, extra stages, or wholly different flows; Strategy, composition, or explicit workflows avoid fighting inheritance.
- Runtime selection among peer algorithms is the main requirement; Strategy expresses that without constructing a subclass hierarchy.
- The base class changes frequently or hooks require deep knowledge of its private fields, creating a fragile base-class coupling rather than a stable skeleton.

## Examples

Links to runnable code (same scenario, four languages):

- `examples/elixir/template-method/`
- `examples/dart/template-method/`
- `examples/go/template-method/`
- `examples/rust/template-method/`

Expected outcome: each implementation demonstrates the fixed extraction-transform-load sequence, checkpoint or idempotent-retry behavior, hook ordering, and resource-release or cleanup guidance. Elixir and Dart also execute an ambiguous or failed load that leaves the checkpoint unchanged; Go and Rust print corresponding checkpoint and cleanup guarantees. Output wording, record counts, receipts, and line counts vary by language.

Rendered output and source: [Example Gallery](../../examples/gallery.md#template-method).

## Anti-pattern / Failure Mode

- **Misuse:** every stage is public and overridable, so subclasses can bypass the template's invariant.
- **Review signal:** callers invoke primitive hooks directly or implementations override `runSync` itself.

A deeper problem is **fragile hook contracts**. A base release that starts passing raw instead of validated batches, changes whether a hook owns a connection, or moves transformation after loading silently invalidates every connector. Empty optional hooks are equally risky when the base secretly requires them to initialize state. Review the base and subclasses as one compatibility boundary: contract tests should record hook order, verify default-hook behavior, forbid nested runs where unsupported, and inject exceptions at extract, transform, load, and finalization. The expected assertions are no premature checkpoint, no false success, stable retry keys, and exactly one resource release on every path.

## Related

- [Strategy](strategy.md) — Strategy injects a varying algorithm through composition; Template Method supplies narrow steps through subclass hooks inside a fixed skeleton.
- [Report Generator](../../practice/report-generator.md) — applies invariant job orchestration while isolating report-specific work.
- [Composition over Inheritance](../../principles/general-design.md#12-composition-over-inheritance) — prefer injected collaborators when the skeleton or extension points churn.

## Exercise

1. Add an HTML exporter that varies only `format`, then sketch a variant requiring a chart stage between formatting and saving. Show why the latter no longer fits the existing template and compare a revised explicit stage with a Strategy-based pipeline instead of silently overriding the whole export operation.
2. Make a vendor `transform` hook reject record `r2`, and make a separate load return an ambiguous outcome. Verify both failures release resources exactly once, neither advances checkpoint `0` or finalizes success, and only the ambiguous load is retried with the same stable record keys.

## Self-check

- A connector overrides `runSync` to add validation before extraction. What invariant has been lost? <details><summary>Answer</summary>The base no longer owns the complete sequence or its cleanup and checkpoint boundaries. Add a narrowly specified validation hook if every variant still shares the skeleton, or choose a different workflow abstraction if it does not.</details>
- Why must cleanup run even when the load outcome is ambiguous? <details><summary>Answer</summary>Ambiguity concerns the destination receipt, not the local resources. Connections and files still need deterministic release, while checkpoint advancement and success reporting must wait for a durable outcome.</details>
- When is an identity `transform` default safer than an abstract required hook? <details><summary>Answer</summary>It is safe when doing no transformation is a complete, meaningful operation for many connectors. If skipping transformation would silently violate destination requirements, make the hook required so omission fails at implementation or construction time.</details>
