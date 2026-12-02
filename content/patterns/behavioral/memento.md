# Memento

## Intent

Capture an object's private state as an opaque snapshot so an originator can restore it later without giving the history owner access to its internal representation.

## Motivation

A text editor starts with draft `A`, then an engineer changes it to `AB` and asks History to undo. If History directly edits buffers, cursor positions, and selection ranges, every editor refactor also breaks undo and a partial restore can leave those fields inconsistent. Memento moves capture and interpretation back into `Editor`, while History only retains the sealed result. Undo therefore restores one coherent editor state without teaching the caretaker how editing works.

## Structure

**How to read this diagram:** the caller asks History for checkpoint or undo behavior, but only `Editor` crosses the snapshot boundary to create or interpret state. `History` stores the same opaque object without reading its payload.

```mermaid
flowchart LR
  Caller["Undo action<br/>caller"] -->|requests checkpoint or undo| History["History<br/>caretaker"]
  History -->|asks for capture or restore| Editor["Editor<br/>originator"]
  Editor -->|creates and interprets| Snapshot["Snapshot<br/>memento"]
  History -->|retains without inspecting| Snapshot
```

- **Caller (`Undo action`)** — requests a checkpoint or restoration; it does not assemble editor fields itself.
- **Originator (`Editor`)** — owns the private model, captures an immutable copy, validates a snapshot, and atomically replaces its state.
- **Memento (`Snapshot`)** — carries sealed state plus restoration metadata such as schema and base version; outsiders cannot use it as a mutable model.
- **Caretaker (`History`)** — owns snapshot lifetime, stack capacity, and undo/redo selection while treating payload bytes or fields as opaque.

## Consequences

- **Benefit:** restoration preserves encapsulation because validation and reconstruction stay behind the originator's boundary rather than leaking field knowledge into History.
- **Cost:** frequent deep snapshots multiply memory and copying work; bounded history, structural sharing, or deltas become necessary as the model grows.
- **Boundary condition:** a snapshot rewinds internal state, not emails, payments, cloud deployments, or other external effects. Those require explicit compensation and must not be reported as undone merely because a model restore succeeded.

## Basic Recap

Memento separates **who owns state knowledge** from **who owns snapshot lifetime**. The originator decides what constitutes a complete restorable state, and the caretaker decides which saved point to offer. Restore is a validation-and-swap operation, not a license to mutate the live object field by field. Use Command when inverse operations express the undo semantics better, especially when external effects need compensation rather than state replacement.

## Complex Scenario

A visual infrastructure editor lets engineers rearrange a deployment graph, edit node settings, and undo several changes before publishing. `GraphEditor` creates versioned mementos containing its internal layout and configuration, while `History` retains a bounded stack. Publishing remains separate: restoring a draft changes only the editor model and never claims to undeploy resources.

**Scenario handoff:** `Editor` becomes `GraphEditor`, `Snapshot` becomes a schema-versioned `GraphSnapshot`, and `History` remains the caretaker. The introductory cursor and buffer constraint becomes graph consistency and concurrent-save detection; snapshots now need `schemaVersion` and `baseSavedVersion`, but the caretaker still cannot inspect nodes or edges.

### Worked capture, restore, and rejection trace

Start with saved version `7` and graph nodes `[app, db]`. The engineer captures that state, adds `cache` to make draft version `8`, and then requests undo while the saved version is still `7`.

**How to read this diagram:** the upper path shows snapshot capture crossing from originator to caretaker. The restore alternatives show that only a valid snapshot with a matching base version reaches the model-swap boundary; rejection leaves the current draft unchanged and performs no deployment.

```mermaid
sequenceDiagram
  autonumber
  participant Engineer
  participant History as History<br/>caretaker
  participant Editor as GraphEditor<br/>originator
  participant Snapshot as GraphSnapshot<br/>memento

  Engineer->>History: checkpoint()
  History->>Editor: capture()
  Editor->>Snapshot: seal(schema=2, baseSavedVersion=7, nodes=[app, db])
  Snapshot-->>History: opaque snapshot
  History-->>Engineer: retained with capacity=3
  Engineer->>Editor: addNode(cache)
  Editor-->>Engineer: draftVersion=8 savedVersion=7
  Engineer->>History: undo()
  History->>Editor: restore(snapshot, currentSavedVersion=7)
  alt Schema valid and base version matches
    Editor->>Editor: validate complete candidate before swap
    Editor-->>History: restored nodes=[app, db]
    History-->>Engineer: draft changed only no deployment
  else Bad schema or saved version advanced
    Editor--xHistory: bad_schema or conflict(requiresMerge=true)
    History-->>Engineer: restore rejected current draft unchanged
  end
```

1. `GraphEditor` seals schema `2`, base saved version `7`, and `[app, db]`; History stores the result without reading the graph.
2. Adding `cache` changes only the live draft. The retained snapshot remains immutable, so later edits cannot rewrite history.
3. Undo returns that exact snapshot to the originator. Because `baseSavedVersion=7` still matches the current saved version, the editor validates a complete candidate and swaps it in atomically.
4. The observable result is a draft containing `[app, db]`; `cache` is absent from the restored model and no cloud action occurs.
5. If another collaborator advances the saved version to `8`, or if schema `2` cannot be decoded, the alternative returns a conflict or validation error. There is no partial swap and History does not attempt a field-level repair.

### Edge cases

- **Memory pressure:** full deep snapshots of a large graph can exhaust memory. Structural sharing or deltas can help, but history must remain immutable and size limits must be explicit.
- **Concurrency:** restoring an old memento while another user has saved a newer draft requires a version check or merge decision, not silent last-writer-wins.
- **Partial failure:** deserialization may fail midway because a plugin is missing. Restore should validate into a temporary model and swap only after the complete snapshot is usable.
- **Branching history:** a new edit after undo normally invalidates the redo branch; retaining it without an explicit branch model can restore a future that no longer belongs to the current draft.
- **Persistence and secrets:** snapshots that survive upgrades need schema migration, authenticated storage where appropriate, and a policy that excludes credentials and live sessions.

**Sketch** (illustrative pseudocode, not runnable):

```text
GraphEditor.capture():
    return GraphSnapshot(
        schemaVersion = CURRENT,
        baseSavedVersion = this.savedVersion,
        state = immutableCopy(this.internalGraph)
    )

History.undo(currentSavedVersion):
    snapshot = stack.popOrReturnEmpty()
    if snapshot is empty:
        return Unchanged(reason = NO_SNAPSHOT)
    return editor.restore(snapshot, currentSavedVersion)

GraphEditor.restore(snapshot, currentSavedVersion):
    if snapshot.baseSavedVersion != currentSavedVersion:
        return Conflict(requiresMerge = true)
    candidate = validateCompleteSnapshot(snapshot)  # may return bad_schema
    if candidate.failed:
        return Unchanged(reason = candidate.error)
    replaceModelAtomically(candidate)
    notifyDraftChanged()  # no infrastructure deployment
    return RestoredDraft()
```

## When to Use / When Not to Use

Use when:
- Users need undo, rollback, or checkpoints over private state whose consistency rules belong to one originator.
- A caretaker must manage snapshot lifetime without depending on internal fields, and restore can validate before an atomic swap.
- Snapshot size and retention can be bounded, and external side effects have a separate compensation model.

Avoid when:
- State is huge and copied often; commands with inverse operations, event deltas, or explicit versioned saves may cost less.
- Callers legitimately need structured, queryable saved data; an explicit save/load representation is clearer than an opaque memento.
- The real requirement is replaying or compensating actions rather than replacing object state; Command or a workflow journal is the closer fit.

## Examples

Links to runnable code (same scenario, four languages):

- `examples/elixir/memento/`
- `examples/dart/memento/`
- `examples/go/memento/`
- `examples/rust/memento/`

Expected outcome: all four traces demonstrate bounded snapshot history, a version conflict, rejection of an invalid snapshot without a model swap, and a successful draft restore that triggers no infrastructure deployment. Output wording, graph formatting, validation errors, and line counts vary by language; those behavioral checkpoints are the shared contract.

Rendered output and source: [Example Gallery](../../examples/gallery.md#memento).

## Anti-pattern / Failure Mode

- **Misuse:** History treats a memento as a public editable copy of the model.
- **Review signal:** restore logic outside the originator reads or writes snapshot payload fields.

The less obvious failure is **claiming a broader rollback than the snapshot can provide**. Restoring `replicas=2` does not undo a already-published scaling action, and restoring a payment draft does not refund a charge. Persisted snapshots also create operational obligations: encrypt sensitive state, exclude sessions and capabilities, version the schema, and test decode failure before any mutation. Fault-injection tests should prove that an empty stack, corrupt payload, stale base version, and failed candidate validation all leave the live model and external systems unchanged.

## Related

- [Command](command.md) — Command can encapsulate inverse actions and compensation; Memento replaces internal state from an earlier snapshot.
- [Prototype](../creational/prototype.md) — Prototype creates an independent copy now, while Memento preserves a sealed earlier state for later restoration.
- [Deterministic Testing](../../principles/testing.md#75-deterministic-testing) — immutable snapshots can reproduce a known state, provided inputs and external effects are controlled separately.

## Exercise

1. Capture three graph drafts with History capacity `2`, then request undo three times. Verify that only the two newest snapshots can restore, the oldest request returns `NO_SNAPSHOT`, and every failed request leaves the current graph unchanged.
2. Restore a valid snapshot after incrementing the saved version, then repeat with matching versions but a corrupt schema. Compare the conflict and validation results, and assert in both cases that no deployment or notification of successful publishing occurs.

## Self-check

- A caretaker needs to exclude one sensitive node before storing a snapshot. Why is filtering it in History the wrong boundary? <details><summary>Answer</summary>History would need to understand graph structure and consistency rules. The originator should decide what can safely enter a sealed snapshot, with a persistence policy governing encryption and retention.</details>
- A snapshot restores `desiredReplicas=2` after a deployment already scaled the service to `5`. Has undo rolled back the system? <details><summary>Answer</summary>No. Only the editor model changed. A separate, explicitly confirmed deployment or compensating workflow is required before claiming that infrastructure was rolled back.</details>
- Why validate into a candidate instead of clearing the live graph and populating it during decoding? <details><summary>Answer</summary>A decode or plugin failure would otherwise leave a partially restored live model. Candidate validation preserves the last valid state until a complete atomic swap is possible.</details>
