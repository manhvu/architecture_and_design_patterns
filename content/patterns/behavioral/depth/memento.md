# Memento — Depth

> Main page: [memento](../memento.md).

## Basic Recap

Memento captures an object's state so it can be restored later without exposing
the object's internal representation to caretakers. The originator creates and
interprets its snapshots, while a caretaker stores and retrieves them. This
preserves encapsulation and supports features such as undo or checkpointing.
A memento records internal state, not every external effect the originator may
have caused since the snapshot.

## Complex Scenario

A visual infrastructure editor lets engineers rearrange a deployment graph,
edit node settings, and undo several changes before publishing. The graph
originator creates versioned mementos containing its internal layout and
configuration, and the history caretaker retains a bounded stack. Publishing to
cloud infrastructure remains a separate operation. Restoring a draft therefore
changes only the editor model and never claims to undeploy resources.

**Edge cases**

- **Memory pressure:** Full deep snapshots of a large graph can exhaust memory;
  structural sharing or deltas can help, but history must remain immutable and
  size limits must be explicit.
- **Concurrency:** Restoring an old memento while another user has saved a newer
  draft requires a version check or merge decision, not silent last-writer-wins.
- **Partial failure:** Deserialization may fail midway because a plugin is
  missing; restore should validate into a temporary model and swap only after
  the complete snapshot is usable.

The memento format needs schema versioning and secret handling if snapshots
leave process memory or survive application upgrades.

**Sketch** (illustrative pseudocode, not runnable):

```text
GraphEditor.capture():
    return Memento(
        schemaVersion = CURRENT,
        baseVersion = this.version,
        state = immutableCopy(this.internalGraph)
    )

History.restore(snapshot):
    candidate = GraphEditor.fromValidatedSnapshot(snapshot)
    if snapshot.baseVersion != currentSavedVersion:
        return Conflict(requiresMerge = true)
    editor.replaceModelAtomically(candidate)
    editor.notifyDraftChanged()  # no infrastructure deployment
```

## Anti-Pattern / Failure Modes

- **Misuse symptom:** Caretakers read and modify memento fields, turning the
  snapshot into a public duplicate of the model. Capturing database sessions,
  listeners, credentials, or entire service graphs makes restore unsafe and
  breaks the boundary the pattern is meant to protect.
- **Review signal:** Look for mementos serialized without version or sensitivity
  policy, unbounded undo stacks, and restore methods that mutate the live model
  before validation completes. Claims that undo reverses emails, payments, or
  deployments are a product-level warning that internal snapshots are being
  confused with external compensation.