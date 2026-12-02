# Prototype

## Intent

Create an independent object by copying a configured exemplar, then adjust only the differences, with an explicit policy for which nested state is duplicated and which immutable state is shared.

## Motivation

A game spawns dozens of goblins from one approved base configuration, with small tweaks such as higher speed or damage. Rebuilding every goblin through the full setup repeats asset loading and lets supposedly common stats drift between construction calls. A prototype keeps one tuned base goblin and clones it before applying each variant's changes. The outcome is consistent reuse of expensive setup, but only if cloning separates mutable state: a shallow copy that shares health or inventory would let one spawned goblin unexpectedly modify the base and its siblings.

## Structure

**How to read this diagram:** `Spawner` is the caller, the registry retrieves the configured prototype, `Goblin` is the cloning abstraction, and `BaseGoblin` is the concrete prototype from which independent variants are produced.

```mermaid
flowchart LR
  Spawner["Spawner<br/>client"] -->|requests variant| Registry["PrototypeRegistry<br/>prototype lookup"]
  Registry -->|returns configured exemplar| Base["BaseGoblin<br/>concrete prototype"]
  Base -->|implements clone contract| Goblin["Goblin<br/>prototype abstraction"]
  Base -->|clone then raise speed| Fast["FastGoblin<br/>independent clone"]
  Base -->|clone then raise damage| Strong["StrongGoblin<br/>independent clone"]
  Fast -->|same contract| Goblin
  Strong -->|same contract| Goblin
```

- **Client (`Spawner`)** — asks for a configured starting point and applies variant-specific changes after cloning.
- **Prototype registry** — owns lookup of approved exemplars, not the copy semantics of every nested field.
- **Prototype abstraction (`Goblin`)** — defines cloning with an explicit ownership and copy-depth contract.
- **Concrete prototype (`BaseGoblin`)** — captures tuned state and knows how to duplicate it safely.
- **Clones** — receive independent mutable state while possibly sharing immutable assets with the source.

Adaptation note: in Elixir prefer copying immutable maps/structs; in Rust derive `Clone` where its semantics fit. The lesson is clone-then-tweak with deliberate ownership, not a particular clone keyword.

## Consequences

- **Benefit:** variants reuse a validated, expensive configuration without repeating setup or requiring a subclass for every combination of tweaks.
- **Benefit:** immutable nested values can be shared deliberately, reducing memory without coupling editable state.
- **Cost:** deep versus shallow copy decisions, cycles, fresh identities, and native-resource cleanup make a seemingly simple clone operation difficult to specify.
- **Boundary:** cloning is appropriate only when the new object's lifetime is independent; observers, sessions, or other links that should follow the source need a different sharing design.

## Basic Recap

Prototype turns an existing, configured instance into the specification for a new one. Its central design work is not copying top-level fields but deciding ownership below the surface: duplicate mutable descendants, share immutable values, and remap identities deliberately. Builder is preferable when no trustworthy exemplar exists and ordered construction rules matter; Flyweight instead shares intrinsic state among many consumers. A successful clone can evolve without writing back to its source, which also distinguishes it from a Memento captured for later restoration.

## Complex Scenario

A document editor offers complex page templates containing nested text blocks, style objects, comment threads, and references to large image assets. Creating a page from a template should duplicate the editable block tree and comments while sharing immutable asset blobs. A prototype registry stores approved templates, and each clone receives identifiers appropriate to its copy scope so later edits do not alter the exemplar. Simple field copying is unsafe because two pages would otherwise share mutable descendants.

**Scenario handoff:** `Spawner` corresponds to the editor client, `PrototypeRegistry` to `TemplateRegistry`, `BaseGoblin` to an approved `Page` template, and goblin clones to page drafts. Speed/damage tweaks correspond to assigning an owner and changing draft content. The runnable examples use this same template scenario. The constraint that grows is graph ownership: pages contain cycles or repeated references and large assets, so copy context and memory policy matter as much as obtaining a new top-level object.

### Worked clone and partial-copy trace

Start with approved template `tmpl-1`, source page ID `1`, one block containing `title`, and immutable asset `img-abc`. The editor requests a draft for `alice`. The normal path returns a DRAFT owned by Alice, shares the asset, and leaves the source text unchanged after an edit. The alternative fails while copying a nested block and publishes no draft.

**How to read this diagram:** `CopyContext` coordinates fresh IDs and repeated references. The normal path distinguishes copied editable state from shared immutable assets; the failed path discards the incomplete destination rather than returning it.

```mermaid
sequenceDiagram
  autonumber
  participant Editor as EditorClient
  participant Registry as TemplateRegistry
  participant Source as Page<br/>approved prototype
  participant Context as CopyContext
  participant Draft as Page<br/>new draft

  Editor->>Registry: instantiate(tmpl-1, owner=alice)
  Registry->>Source: cloneUsing(context)
  Source->>Context: allocate id and memoize source-to-copy mapping
  Context-->>Source: draft id=page-1
  Source->>Draft: copy blocks and comments, share img-abc
  alt Nested block copy fails
    Source--xRegistry: copy failed
    Registry-->>Editor: error, incomplete draft discarded, source unchanged
  else Copy completes
    Source-->>Registry: independent draft with shared immutable asset
    Registry->>Draft: set owner=alice and status=DRAFT
    Registry-->>Editor: draft(page-1, alice, DRAFT)
    Editor->>Draft: change title to Revised title
    Editor->>Source: read title
    Source-->>Editor: title unchanged
  end
```

1. The registry resolves approved template `tmpl-1`; the caller does not clone an arbitrary or partially configured page.
2. `CopyContext` allocates the draft identity and records source-to-copy mappings before descending, preserving cycles and repeated references deliberately.
3. The page duplicates editable blocks and comments but shares `img-abc`, avoiding both mutable coupling and unnecessary blob duplication.
4. If a nested copy fails, the incomplete destination and any new native resources are discarded. The editor receives an error, and source ID `1` and text `title` remain untouched.
5. On success, the registry sets `owner=alice` and `status=DRAFT` before returning the page. Changing the draft's title does not change the source, while both can safely reference the same immutable asset.

### Edge cases

- **Memory pressure:** deep-copying every image blob multiplies memory use; content-addressed immutable assets should be shared, with reference lifetimes managed independently from the editable page tree.
- **Concurrency:** two users cloning one template must not observe a temporary identifier remap or mutate shared clone bookkeeping. Give each operation its own context and define whether IDs need process-wide or only draft-local uniqueness.
- **Partial failure:** failure while copying one nested object must discard the incomplete clone and any newly allocated native resources, leaving the source template untouched.
- **Cycles and aliases:** without a memo, cyclic graphs can recurse forever and repeated references can accidentally become unrelated duplicates.

Use a copy context to preserve cycles and repeated references deliberately, rather than letting each object recursively clone without coordination.

**Sketch** (illustrative pseudocode, not runnable):

```text
TemplateRegistry.instantiate(templateId, owner):
    source = registry.approved(templateId)
    context = CopyContext(idAllocator, memo = {})
    try:
        draft = source.cloneUsing(context)
        draft.owner = owner
        draft.status = DRAFT
        return draft
    except CopyFailure:
        discardIncompleteCopyAndResources(context)
        return CopyError(sourceUnchanged = true)

Page.cloneUsing(context):
    copy = newPageSkeleton(context.freshId())
    context.memo[this] = copy
    copy.blocks = deepCopyMutable(blocks, context)
    copy.assets = shareImmutableReferences(assets)
    copy.comments = deepCopyMutable(comments, context)
    return copy
```

## When to Use / When Not to Use

Use when:
- Many similar objects differ slightly, setup is costly or repetitive, and an approved exemplar captures the desired starting state.
- Copy depth, identity remapping, and immutable sharing can be specified and tested as part of the cloning contract.
- Independent clones avoid a growing subclass hierarchy for combinations of configured values.

Avoid when:
- Construction is already trivial or no reliable exemplar exists; use a constructor, factory, or Builder rather than cloning arbitrary state.
- Copies must stay live-linked to the original, or mutable sessions and listeners would make independence unsafe.
- The goal is primarily memory sharing rather than independent variation; Flyweight is the closer neighboring pattern, while Memento is for restoring prior state.

## Examples

Links to runnable code (same scenario, four languages):

- `examples/elixir/prototype/`
- `examples/dart/prototype/`
- `examples/go/prototype/`
- `examples/rust/prototype/`

Expected outcome: every implementation creates drafts from an approved page template, reports clone or copy-context bookkeeping, shares immutable asset references, preserves the source, and rejects or discards an incomplete copy. Identity behavior is implementation-specific: Elixir, Dart, and Go print distinct IDs for the shown clones, while Rust creates a fresh context per instantiation and can reuse the same numeric ID in separate scopes. Go additionally mutates a copied block to prove source isolation. Output wording and line counts vary; the ownership, sharing, failure, and source-preservation checkpoints are the contract.

Rendered output and source: [Example Gallery](../../examples/gallery.md#prototype).

## Anti-pattern / Failure Mode

- **Misuse:** using a generic shallow clone while assuming that nested mutable state becomes independent.
- **Review signal:** editing a clone changes the source or a sibling, or source objects receive clone events and lifetime callbacks.

Reflection-based copying makes this risk harder to see because fields acquire copy behavior accidentally rather than through an ownership policy. Database sessions, listeners, caches, and native handles need explicit rebuild, share, or omit decisions; recursively copying everything is not a safe universal remedy. Review tests should mutate nested values on both sides, exercise cycles and repeated references, verify the intended ID scope, and measure asset memory over repeated clones. A failed mid-copy test should also check resource disposal and confirm that no partial object escapes.

## Related

- [Builder](builder.md) — constructs and validates a fresh object step by step instead of copying an exemplar.
- [Flyweight](../structural/flyweight.md) — shares repeatable intrinsic state rather than creating independently editable clones.
- [Memento](../behavioral/memento.md) — captures state for restoration rather than using an exemplar as a creation template.
- [Composition over Inheritance](../../principles/general-design.md#12-composition-over-inheritance) — supports configured exemplars instead of a subclass for every variation.

## Exercise

1. Add a third goblin clone with different health and prove that editing its nested inventory leaves both the base and sibling clones unchanged. Add a deliberately shared immutable asset and verify that sharing is intentional rather than a side effect of shallow copying.
2. In one template example, introduce a repeated block reference and a failure during the second block copy. Verify that the repeated reference follows the documented memo policy, no partial draft is returned, allocated resources are discarded, and the source remains byte-for-byte unchanged.

## Self-check

- Why is “deep-copy everything” not always the correct fix for shared mutable state? <details><summary>Answer</summary>It can duplicate large immutable assets, sessions, or resources whose lifetimes should not be copied. The clone contract should duplicate editable descendants, share safe immutable values, and explicitly rebuild or omit external collaborators.</details>
- Two concurrent clones use one mutable memo and ID allocator. What can go wrong? <details><summary>Answer</summary>One operation can observe the other's temporary mappings or IDs, producing aliasing, collisions, or corrupted graphs. Use isolated copy contexts or synchronize them and define the required identity scope.</details>
- A new page should update automatically whenever its template changes. Why is Prototype the wrong model? <details><summary>Answer</summary>Prototype creates an independent snapshot whose later edits do not follow the source. A shared reference, live subscription, or explicit re-instantiation policy better matches ongoing linkage.</details>
