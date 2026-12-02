# Composite

## Intent

Treat individual components and groups of components through one shared contract, so a client can invoke an operation on a whole tree without type-checking leaves versus containers. Composites delegate to children and combine their results; leaves provide the base case.

## Motivation

A backup tool must total the size of a small file tree: a root folder holds `file-a` (100 KB) and a subfolder `docs` holding `file-b` (250 KB). If the client loops differently for files and folders at every depth, each new grouping rule adds more type checks and makes deep nesting harder to handle. With Composite, both types expose `size`: `File` returns its own size, while `Folder` calls `size` on each child and sums the answers. One `root.size` call therefore returns 350 KB through recursive delegation, with no client branch for file versus folder.

## Structure

**How to read this diagram:** the client sees only the component abstraction. A leaf fulfills it directly, while a composite both fulfills the same contract and contains child components, creating the recursive whole-part structure.

```mermaid
flowchart TD
  Client["BackupTool<br/>client"] -->|calls size once| Entry["Entry<br/>component abstraction"]
  File["File<br/>leaf component"] -->|implements own size| Entry
  Folder["Folder<br/>composite component"] -->|implements by reducing children| Entry
  Folder -->|contains zero or more children| Entry
```

- **Client (`BackupTool`)** — starts an operation at any node and remains unaware of that node's concrete type.
- **Component (`Entry`)** — is the shared abstraction for operations such as `size`, including how results and failures are represented.
- **Leaf (`File`)** — is a single component that computes its own result and has no child traversal.
- **Composite (`Folder`)** — is a container component that delegates to children in a defined order or concurrency policy and reduces their outcomes.

## Consequences

- **Benefit:** recursive operations and deeper nesting require no client-side concrete-type branches, and groups can appear anywhere the component contract is accepted.
- **Cost:** the common interface can pressure leaves to expose meaningless child-management methods, while recursive diagnostics and cancellation need deliberate design.
- **Boundary:** Composite models containment trees, not arbitrary dependency graphs; shared nodes, cycles, and cross-links need identity and traversal rules beyond the basic pattern.

## Basic Recap

Composite moves leaf-versus-group knowledge from the caller into the components themselves. The caller expresses one operation, leaves terminate recursion, and containers decide how child results become a group result. Decorator also wraps a component behind the same interface, but its chain normally adds behavior around one inner object rather than representing a many-child whole-part tree. When the structure is really a graph, or when leaves and groups have no meaningful shared operation, explicit node types and a graph traverser are clearer than forced uniformity.

## Complex Scenario

A CI runner models a pipeline as jobs, sequential groups, and parallel groups. The scheduler can request execution, cancellation, or a status summary through the same `PipelineComponent` interface at any depth. Leaves run individual jobs, while composites coordinate their children and reduce job outcomes into a group outcome. A nested optional test suite therefore behaves like any other stage from the scheduler's perspective.

**Scenario handoff:** `BackupTool` corresponds to `Scheduler` (the client), `Entry` to `PipelineComponent` (the component abstraction), `File` to `JobLeaf` (the leaf), and `Folder` to `SequentialGroup` and `ParallelGroup` (the composites). The constraint changes from deterministic summation to execution policy: order, bounded fan-out, cancellation, and preservation of failed child outcomes now determine the group result.

### Worked nested execution trace

Start with a parallel root whose children are `build`, a sequential test group, and `scan`, with fan-out limit `2`. The sequential group contains `unit`, failing `integration`, and `lint`, using stop-on-failure. The main trace skips `lint`, still runs the independent `scan`, and returns a group outcome containing the child details.

**How to read this diagram:** the scheduler makes one call, and each composite forwards that call through the component contract. The alternative shows why stop-versus-continue belongs to the sequential composite rather than to scheduler type checks.

```mermaid
sequenceDiagram
  autonumber
  participant S as Scheduler<br/>client
  participant P as ParallelGroup<br/>root composite
  participant Q as SequentialGroup<br/>nested composite
  participant U as UnitJob<br/>leaf
  participant I as IntegrationJob<br/>leaf
  participant L as LintJob<br/>leaf

  S->>P: run(root, fanout=2)
  P->>Q: run(stopOnFailure=true)
  Q->>U: run()
  U-->>Q: success(unit)
  Q->>I: run()
  I-->>Q: failed(integration)
  alt Stop on failure
    Note over Q,L: lint is not invoked
    Q-->>P: failed with unit and integration outcomes
  else Continue on failure
    Q->>L: run()
    L-->>Q: success(lint)
    Q-->>P: partial outcomes including lint
  end
  P->>P: run independent build and scan within limit
  P-->>S: GroupOutcome with child results and cancellation state
```

1. `Scheduler` invokes `run` on the root without discovering which descendants are jobs or groups.
2. `ParallelGroup` delegates to the nested `SequentialGroup`; that composite invokes `unit` and then `integration` through the same leaf contract.
3. With stop-on-failure, the integration failure prevents the `lint` call. The sequential group returns the failure together with the completed child outcomes instead of collapsing them into an unexplained boolean.
4. With continue-on-failure, `lint` runs and its result joins the group outcome. In either policy the parallel root coordinates independent `build` and `scan` within its fan-out bound, then returns the combined outcome and cancellation state to the scheduler.

### Edge cases

- **Ordering:** Sequential groups must stop or continue after failure according to an explicit policy, while dependency links between branches must not be mistaken for ordinary parent-child containment.
- **Concurrency:** Parallel groups need bounded fan-out and cancellation that reaches running descendants without corrupting the shared result reducer.
- **Partial failure:** A group with canceled, failed, and successful children must preserve each outcome instead of returning an ambiguous single failure.
- **Cycles and reuse:** Traversal needs a visited set and a defined shared-node policy if the configuration format permits reused nodes; otherwise a cycle turns one uniform call into unbounded recursion.

**Sketch** (illustrative pseudocode, not runnable):

```text
SequentialGroup.run(context):
    outcomes = ResultSet()
    for child in children:
        result = child.run(context)
        outcomes.record(child.id, result)
        if result.failed and policy.stopOnFailure:
            return outcomes.reduce(policy)
    return outcomes.reduce(policy)

ParallelGroup.run(context):
    children.ready(context).forEach(scheduleWithLimit)
    for completion in completions:
        outcomes.record(completion.childId, completion.result)
        if policy.shouldCancel(completion.result):
            context.cancelRemaining()
    return reduceOutcomes(outcomes, policy)

JobLeaf.run(context):
    return runner.execute(this.jobSpec, context.cancellation)

Pipeline.status():
    return root.summarizeUsing(visited = {})
```

## When to Use / When Not to Use

Use when:

- Data forms a true part-whole tree, such as files, menus, organization charts, or nested execution stages.
- Clients should apply operations such as size, render, execute, or export uniformly without concrete-type checks.
- Each composite can define clear ordering, result-reduction, cancellation, and cycle policies.

Avoid when:

- The structure is flat; direct iteration over one item type is simpler.
- Leaves and groups need wholly different operations or callers still downcast constantly; separate contracts will communicate capabilities more honestly.
- A single wrapper adds one responsibility around one component rather than modeling many children; use Decorator. For graph dependencies or reusable cross-linked nodes, use an explicit graph and traversal algorithm.

## Examples

Links to runnable code (same CI-pipeline scenario, four languages):

- `examples/elixir/composite/`
- `examples/dart/composite/`
- `examples/go/composite/`
- `examples/rust/composite/`

Expected outcome: every implementation prints sequential failure-policy behavior and preserves successful and failed child outcomes in group results. Outputs also cover nested summarization, bounded execution or cancellation, and visited-set traversal guidance, but not every language executes every safeguard. Exact tree shapes, result formatting, and line counts vary; some concurrency and cycle protections are explicitly simulated.

Rendered output and source: [Example Gallery](../../examples/gallery.md#composite).

## Anti-pattern / Failure Mode

- **Misuse:** forcing leaves and containers to share operations that are meaningless for leaves.
- **Review signal:** leaf methods mostly throw `unsupported`, while callers still branch on `isGroup` to discover capabilities.

The operational failure is **uniformity that erases structure-aware behavior**. A group may report `failed` after continuing to launch unsafe siblings, cancel only direct children, or lose which nested job failed. Graph links disguised as children can also cause repeated execution or infinite recursion. Review deep nesting, shared-node identity, cycle detection, cancellation propagation, bounded fan-out, and per-child diagnostics. Keep child management out of the component contract when it is not meaningful to all nodes, and keep dependency edges separate from containment edges.

## Related

- [Decorator](decorator.md) — Composite forms many-child trees; Decorator layers responsibilities around an inner component.
- [Iterator](../behavioral/iterator.md) — Iterator can walk the composite without exposing child storage, but does not define whole-part result reduction.
- [Visitor](../behavioral/visitor.md) — Visitor adds node-specific operations over a stable structure instead of putting every operation in the shared component contract.
- [Composition over Inheritance](../../principles/general-design.md#12-composition-over-inheritance) — behavior is built from composed parts rather than inherited leaf/group variants.

## Exercise

1. Add a `count` operation that returns the number of files in a subtree, with folders contributing zero themselves. The original root must report `2` without any client branch on file versus folder; add a nested folder to prove recursion still works.
2. Extend one runnable CI example with a failing middle job inside a nested sequential group. Verify that stop-on-failure skips the later sibling, continue-on-failure records it, and the parallel root preserves every child outcome. Then introduce a reused node or cycle and demonstrate that visited-set traversal terminates instead of recursing forever.

## Self-check

- Why is `if node.isFolder` in the scheduler a warning sign even when execution still works? <details><summary>Answer</summary>The caller has taken back traversal knowledge that composites should own. New group types would require scheduler edits, whereas the shared contract should let each node handle its own delegation.</details>
- A parallel group returns only its first failed child. Which design decision needs review? <details><summary>Answer</summary>Its result-reduction contract. Preserve per-child success, failure, and cancellation outcomes, then derive the group status explicitly so diagnostics and compensation decisions retain necessary detail.</details>
- Why does adding a visited set not automatically make every dependency graph a valid Composite? <details><summary>Answer</summary>Cycle protection fixes recursion safety, not semantics. Shared execution, multiple parents, and dependency ordering still need graph policies distinct from whole-part containment.</details>
