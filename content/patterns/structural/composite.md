# Composite

## Intent

Treat single items and groups of items through one shared contract, so client code handles a whole tree the same way it handles one leaf.

## Motivation

A backup tool must total the size of a small file tree: a root folder holds `file-a` (100 KB) and a subfolder `docs` holding `file-b` (250 KB). Special-casing files versus folders at every step litters the code with type checks, and each new grouping rule edits them all. The composite gives files and folders one `size` step — a file returns its own size, a folder sums its children — so totaling the tree is one uniform call.

## Structure

```mermaid
flowchart TD
  Client --> Node[Entry Contract]
  Node --> File[File Leaf]
  Node --> Folder[Folder Composite]
  Folder --> Node
```

- Component (Entry) — the shared contract with a `size` step.
- Leaf (File) — a single item; reports its own size.
- Composite (Folder) — holds child entries and sums their sizes recursively.
- Client — calls `size` once, unaware whether it holds a file or a folder.

## Consequences

- Benefit: tree operations stay uniform — new operations and deeper nesting need no client branching.
- Cost / trade-off: the shared contract can leak odd steps onto leaves (a file has no children); keeping every node honest takes discipline.

## When to Use / When Not to Use

Use when:

- Data forms a part-whole tree (files, menus, org charts) and clients should treat one item and a group alike.
- Operations like size, render, or export must recurse without client-side type checks.

Avoid when:

- The structure is flat or leaves and groups need wholly different operations — the shared contract becomes misleading.
- Ordering or distinct child roles matter more than uniform treatment.

## Examples

Links to runnable code (same scenario, four languages):

- `examples/elixir/composite/`
- `examples/dart/composite/`
- `examples/go/composite/`
- `examples/rust/composite/`

Expected outcome: listing the tree contents and printing the total size of 350 KB.

## Anti-pattern / Failure Mode

- Misuse: Forcing leaf and container to share operations that make no sense for leaves.
- Review signal: Leaves throwing 'unsupported' for half the interface.
- See [depth](depth/composite.md) for edge cases and failure walkthrough.

## Related

- [Decorator](decorator.md) — uniform trees vs combinable wrappers.
- [Iterator](../behavioral/iterator.md) — walk the tree without exposing storage.
- [Visitor](../behavioral/visitor.md) — add operations over the structure without editing it.

## Exercise

Add a `count` step returning the number of files in a subtree (folders count 0 themselves). Root must report 2 without any client branching on file versus folder.

## Self-check

- Where does the recursion live? <details><summary>Answer</summary>In the folder composite — it calls `size` on each child, which recurses for subfolders.</details>
- What does the client skip? <details><summary>Answer</summary>Type checks — it calls one step on the contract and never asks file-or-folder.</details>
- When is Composite wrong? <details><summary>Answer</summary>When leaves and groups share no meaningful operation; forcing one contract then confuses both.</details>
