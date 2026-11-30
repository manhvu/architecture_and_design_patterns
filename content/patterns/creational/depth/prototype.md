# Prototype — Depth

> Main page: [prototype](../prototype.md).

## Basic Recap

Prototype creates a new object by copying a configured exemplar instead of
rebuilding its state from scratch. The exemplar captures a useful starting
point, and each clone receives the variations needed for its own use. The hard
design decision is copy depth: immutable values can be shared, but mutable
collaborators often need independent copies. A clone operation should make that
ownership boundary explicit.

## Complex Scenario

A document editor offers complex page templates containing nested text blocks,
style objects, comment threads, and references to large image assets. Creating a
page from a template should duplicate the editable block tree and comments while
sharing immutable asset blobs. A prototype registry stores approved templates,
and each clone receives fresh identifiers so later edits do not alter the
exemplar. Simple field copying is unsafe because two pages would otherwise share
mutable descendants.

**Edge cases**

- **Memory pressure:** Deep-copying every image blob multiplies memory use;
  content-addressed immutable assets should be shared, with reference lifetimes
  managed independently from the editable page tree.
- **Concurrency:** Two users cloning one template must not observe a temporary
  identifier remap or mutate shared clone bookkeeping.
- **Partial failure:** Failure while copying one nested object must discard the
  incomplete clone and any newly allocated native resources, leaving the source
  template untouched.

Use a copy context to preserve cycles and repeated references deliberately,
rather than letting each object recursively clone without coordination.

**Sketch** (illustrative pseudocode, not runnable):

```text
TemplateRegistry.instantiate(templateId, owner):
    source = registry.approved(templateId)
    context = CopyContext(idAllocator, memo = {})
    draft = source.cloneUsing(context)
    draft.owner = owner
    draft.status = DRAFT
    return draft

Page.cloneUsing(context):
    copy = newPageSkeleton(freshId())
    context.memo[this] = copy
    copy.blocks = deepCopyMutable(blocks, context)
    copy.assets = shareImmutableReferences(assets)
    copy.comments = deepCopyMutable(comments, context)
    return copy
```

## Anti-Pattern / Failure Modes

- **Misuse symptom:** A generic clone method silently mixes shallow and deep
  copies, and prototypes are used mainly to avoid understandable constructors.
  Mutable caches, database sessions, or listeners accidentally survive cloning
  and connect the new object to the source's lifetime.
- **Review signal:** Check whether clone tests edit nested values in both objects
  and verify identity remapping. Fields copied by reflection without an explicit
  ownership policy, increasing resident memory after repeated clones, and source
  objects receiving clone events are all warning signs.