# Template Method — Depth

> Main page: [template-method](../template-method.md).

## Basic Recap

Template Method defines the skeleton of an algorithm in a base operation and
leaves selected steps to subclasses or hook implementations. The invariant
sequence remains in one place, while variable details are supplied through
primitive operations. Callers invoke the template rather than assembling the
steps themselves. The base class therefore controls extension points and must
make preconditions, resource ownership, and hook ordering clear.

## Complex Scenario

A data synchronization framework defines `runSync` as open checkpoint, extract,
transform, load, and finalize. Vendor integrations implement extraction and
optional transformation, while the base template consistently handles telemetry,
checkpoint progression, and resource cleanup. A failed load can resume from the
last durable checkpoint without rerunning an entire day of extraction. New
connectors override a small set of documented steps instead of copying the
synchronization loop.

**Edge cases**

- **Partial failure:** A checkpoint written before data is durably loaded can
  skip records after a crash, so checkpoint advancement belongs after confirmed
  load and inside a well-defined consistency boundary.
- **Retries:** A retry may repeat an ambiguous load, making idempotent merge keys
  necessary even if the template itself runs the same sequence.
- **Ordering:** Optional hooks such as schema validation must run at a fixed,
  documented point; letting subclasses reorder finalization can bypass cleanup.

Prefer narrow hooks over allowing every step to be replaced. A template that no
longer guarantees its invariant sequence offers little value.

**Sketch** (illustrative pseudocode, not runnable):

```text
SyncTemplate.runSync():
    resources = acquireResources()
    try:
        checkpoint = checkpoints.load(syncKey)
        batch = extract(checkpoint)             # required primitive
        prepared = transform(batch)             # optional hook
        receipt = loadIdempotently(prepared, checkpoint.token)
        checkpoints.advanceAfter(receipt.durable)
        finalizeSuccess(receipt)
    finally:
        releaseResources(resources)

Connector.transform(batch):
    return batch                              # default, deliberately optional
```

## Anti-Pattern / Failure Modes

- **Misuse symptom:** Subclasses override nearly the entire algorithm, call hooks
  in a different order, or must know undocumented base-class fields to work.
  Deep inheritance chains make a small change in the base silently alter every
  integration.
- **Review signal:** Watch for public calls that bypass the template and invoke
  primitive steps directly, empty hooks with surprising required behavior, and
  base methods whose contracts exist only in implementation comments. Connector
  tests should verify crash points around loading and checkpointing, not just a
  successful happy-path sequence.