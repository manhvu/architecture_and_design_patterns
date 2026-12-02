# Visitor

## Intent

Add operations over a stable family of element types without editing those elements, using `accept` callbacks that select a type-specific method on the chosen visitor.

## Motivation

A drawing contains circles and squares, and a caller now needs area, export, and pricing reports. Adding each operation as methods on every shape spreads one report across the hierarchy and forces all shape files open for every new report. Visitor reverses that dependency: `AreaVisitor` contains the whole area operation, while each shape keeps one stable `accept` method that calls the visitor method for its own type. The caller can therefore run a new operation over `[Circle, Square]` without changing shape behavior, provided the set of element kinds remains stable.

## Structure

**How to read this diagram:** the client selects both an operation and a traversal. The first dispatch chooses the concrete visitor, and each element's `accept` performs the second dispatch by calling the visitor method for its concrete element type.

```mermaid
flowchart LR
  Client["Analyze<br/>client"] -->|starts graph walk| Traversal["Traversal<br/>walk and cycle guard"]
  Client -->|selects operation| Contract["ShapeVisitor<br/>visitor contract"]
  Traversal -->|calls accept with visitor| Element["Shape<br/>element contract"]
  Element -->|calls type-specific visit| Contract
  Circle["Circle<br/>concrete element"] -->|implements| Element
  Square["Square<br/>concrete element"] -->|implements| Element
  Area["AreaVisitor<br/>concrete visitor"] -->|implements| Contract
  Export["ExportVisitor<br/>concrete visitor"] -->|implements| Contract
```

- **Client (`Analyze`)** — pairs one graph with one operation and receives the accumulated result or an explicit analysis failure.
- **Traversal** — controls child walking, path construction, and cycle protection without embedding security, cost, or export policy.
- **Element contract and concrete elements (`Shape`, `Circle`, `Square`)** — expose data needed by operations and implement `accept` so the concrete element type selects the correct callback.
- **Visitor contract and concrete visitors (`ShapeVisitor`, `AreaVisitor`, `ExportVisitor`)** — group one complete operation across all supported element types and define result, accumulation, and error semantics.

## Consequences

- **Benefit:** a new operation is localized in one visitor, making its cross-type policy easier to review and leaving stable element classes untouched.
- **Cost:** every visitor must understand every supported element; adding an element type ripples through the entire visitor family and its tests.
- **Boundary condition:** double dispatch selects behavior but does not supply graph traversal, cycle detection, dependency ordering, bounded accumulation, or recovery from malformed nodes. Those contracts must be designed separately.

## Basic Recap

Visitor trades **easy new operations** for **expensive new element kinds**. `accept(visitor)` knows the concrete element, and the visitor knows which operation to perform, so their callback selects the right type-specific implementation without a client-side type switch. Traversal answers where to go next; the visitor answers what the current node means for this operation. If new element kinds are more frequent than new analyses, ordinary polymorphic methods on the elements usually produce less change amplification.

## Complex Scenario

An infrastructure configuration model has stable nodes for compute, database, queue, and network resources. Separate visitors validate security policy, estimate monthly cost, and generate an execution manifest without turning each resource class into a home for all three concerns. A validation visitor returns structured findings attached to resource paths, while the cost visitor combines usage context with node attributes. The resource graph stays independent of the reporting and policy tools built over it.

**Scenario handoff:** `Circle` and `Square` become `ComputeNode`, `DatabaseNode`, `QueueNode`, and `NetworkNode`; `AreaVisitor` and `ExportVisitor` become `SecurityValidator`, `CostEstimator`, and `ManifestVisitor`. `Analyze` now uses an explicit graph `Traversal`. The constraint that changes is graph safety: paths, shared nodes, cycles, unsupported nodes, and dependency ordering matter in addition to selecting the right visit method.

### Worked double-dispatch and unsupported-node trace

Start with root `net-1`, whose children are `web-1` and `db-1`. The database input is `publiclyReachable=true, approved=false`, and the selected operation is `SecurityValidator`.

**How to read this diagram:** each `accept` followed by `visit<Type>` is double dispatch. The supported path returns one located finding; the alternative rejects an unsupported element explicitly instead of silently skipping it or emitting a partial manifest as complete.

```mermaid
sequenceDiagram
  autonumber
  participant Client as Analyze<br/>client
  participant Traversal
  participant Network as NetworkNode<br/>net-1
  participant Compute as ComputeNode<br/>web-1
  participant Database as DatabaseNode<br/>db-1
  participant Validator as SecurityValidator<br/>visitor
  participant Legacy as LegacyNode<br/>unsupported

  alt Supported resource graph
    Client->>Traversal: analyze(root=net-1, visitor=SecurityValidator)
    Traversal->>Network: accept(validator, path=/net-1)
    Network->>Validator: visitNetwork(this, /net-1)
    Validator-->>Network: no finding
    Network-->>Traversal: children=[web-1, db-1]
    Traversal->>Compute: accept(validator, path=/net-1/web-1)
    Compute->>Validator: visitCompute(this, /net-1/web-1)
    Validator-->>Compute: no finding
    Traversal->>Database: accept(validator, path=/net-1/web-1/db-1)
    Database->>Validator: visitDatabase(public=true, approved=false)
    Validator-->>Database: finding(path, PUBLIC_DATABASE)
    Traversal-->>Client: findings=[/net-1/web-1/db-1 PUBLIC_DATABASE]
  else Graph contains unsupported LegacyNode
    Client->>Traversal: analyze(root=legacy, visitor=SecurityValidator)
    Traversal->>Legacy: accept(validator, path=/legacy)
    Legacy--xTraversal: UnsupportedElement(no compatible visit contract)
    Traversal-->>Client: explicit unsupported-type error no complete result claimed
  end
```

1. `Analyze` selects `SecurityValidator`, and `Traversal` visits `net-1` once. `NetworkNode.accept` calls `visitNetwork`, demonstrating that the concrete element chooses the callback while the selected visitor supplies behavior.
2. Traversal follows children in graph order and repeats the same callback mechanism for `web-1`. Neither client nor traversal needs a chain of `if type == ...` checks.
3. At `db-1`, `DatabaseNode.accept` selects `visitDatabase`. The validator evaluates `public=true` and `approved=false`, then adds `PUBLIC_DATABASE` at `/net-1/web-1/db-1`.
4. The supported run returns exactly one finding. A later `CostEstimator` can walk the same nodes with a fresh visitor instance, producing a separate total without changing resource classes or sharing validator state.
5. In the alternative, `LegacyNode` has no compatible visitor contract. Construction or dispatch returns `UnsupportedElement`; validation may report already collected findings as partial diagnostics, but a manifest visitor must not label its incomplete output deployable. A malformed supported node similarly becomes a located finding, and traversal continues only when that error is locally containable.

### Edge cases

- **Ordering:** a manifest visitor must honor dependencies between resources rather than treating traversal order as deployment order; dependency analysis belongs in the operation or an earlier plan.
- **Partial failure:** one malformed resource should produce a located finding and let validation continue where safe, instead of losing all other errors to the first exception.
- **Unsupported elements:** a new node without a compatible `visit` method should fail at implementation, registration, or dispatch with a typed error. An empty callback merely to satisfy compilation silently drops policy coverage.
- **Cycles and shared nodes:** an identity-based visited set prevents infinite recursion and duplicate analysis, but the implementation must use stable node identity rather than a list index reused across graphs.
- **Memory pressure:** reusing one visitor across large graphs can retain every intermediate result, so accumulation needs bounded output or streaming.
- **Concurrency:** a mutable visitor instance cannot be shared by simultaneous analyses unless its accumulation is isolated per traversal.

Traversal control and operation logic should be separated enough to handle cycles or shared nodes without duplicating policy code.

**Sketch** (illustrative pseudocode, not runnable):

```text
DatabaseNode.accept(visitor, path):
    return visitor.visitDatabase(this, path)  # second dispatch

SecurityValidator.visitDatabase(node, path):
    if node.publiclyReachable and not node.explicitlyApproved:
        findings.addBounded(path, PUBLIC_DATABASE)
    return Continue()

Traversal.walkOnce(node, visitor, path, visited):
    if visited.contains(node.identity):
        return AlreadyVisited()
    if not supports(node, visitor):
        return UnsupportedElement(path, node.type)
    visited.add(node.identity)
    result = node.accept(visitor, path)
    if result.isFatal:
        return result
    for child in node.children:
        childResult = walkOnce(child, visitor, path.extend(child.name), visited)
        if childResult.isFatal:
            return childResult
    return Complete()

Analyze.run(root):
    validator = SecurityValidator(findings = StreamSink(limit))
    result = traversal.walkOnce(root, validator, root.path, IdentitySet())
    if result.unsupported:
        return AnalysisError(result, partialFindings = validator.findings)
    return validator.findings.summary()
```

## When to Use / When Not to Use

Use when:
- Element types are stable but operations over them keep growing, such as area, export, pricing, security checks, and manifest generation.
- Each operation's cross-type logic belongs in one reviewable unit and elements can expose a stable, sufficient public contract.
- Traversal identity, accumulation limits, and unsupported-node behavior can be made explicit.

Avoid when:
- New element types appear often; every addition ripples through all visitors, so ordinary polymorphic operations on elements may minimize churn.
- Only one simple operation exists; direct methods or a small function avoid an unnecessary double-dispatch layer.
- The primary problem is walking a collection rather than applying type-specific operations; Iterator addresses traversal without a visitor family.
- Operations require private element internals or mutate nodes during analysis; redesign the public contract or use an explicit transformation instead of hiding coupling in visitors.

## Examples

Links to runnable code (same scenario, four languages):

- `examples/elixir/visitor/`
- `examples/dart/visitor/`
- `examples/go/visitor/`
- `examples/rust/visitor/`

Expected outcome: every trace reports located public-database validation findings and separates dependency analysis from traversal. Each also demonstrates or states bounded result handling and independent visitor state for separate analyses. Dart, Go, and Rust calculate cost totals, while Elixir explicitly reports cycle protection and a single validation finding. Finding paths, cost totals, output wording, and line counts vary by language.

Rendered output and source: [Example Gallery](../../examples/gallery.md#visitor).

## Anti-pattern / Failure Mode

- **Misuse:** a visitor family sits on an element hierarchy whose kinds change more often than its operations.
- **Review signal:** each new node forces broad edits and empty `visit` methods whose only purpose is to compile.

The silent correctness failure is **incomplete analysis presented as complete**. A default no-op for an unknown database variant can omit a public-exposure finding, and a cycle guard keyed by child index can suppress valid nodes or fail to suppress repeats. Mutating resources during validation also makes later visitors depend on traversal order. Review tests should introduce an unsupported node, revisit shared identity through two paths, exceed the finding limit, and run two analyses concurrently with separate accumulators. Require typed partial-or-fatal results, stable identity keys, and an explicit statement that dependency planning—not discovery order—controls any generated manifest.

## Related

- [Iterator](iterator.md) — Iterator abstracts sequential access; Visitor supplies type-specific operations and may use a separate traversal for graphs.
- [Composite](../structural/composite.md) — Composite provides a stable tree of elements over which visitors can operate without embedding each analysis in nodes.
- [Open/Closed](../../principles/solid.md#2-openclosed-principle-ocp) — Visitor opens stable elements to new operations, but deliberately trades away equally cheap extension with new element kinds.

## Exercise

1. Add a `Triangle` element to the introductory drawing and update every visitor, then add a `PerimeterVisitor` without editing element files. Compare the change sets and explain which extension direction Visitor favors.
2. Introduce an unsupported `LegacyNode` into the infrastructure graph, first with an empty catch-all callback and then with a typed `UnsupportedElement` result. Verify that the first version falsely reports complete validation and the second reports partial diagnostics without producing a deployable manifest; repeat with a cycle to confirm bounded, non-repeating traversal.

## Self-check

- Why is `accept` followed by `visitDatabase` called double dispatch? <details><summary>Answer</summary>The client first selects a concrete visitor, and the concrete element's `accept` then selects the type-specific visitor method. Behavior therefore depends on both runtime participants rather than only the visitor or only the element.</details>
- A new `ServerlessNode` appears every month while security and cost operations remain stable. Why should you reconsider Visitor? <details><summary>Answer</summary>Each new element forces every visitor and its tests to change, which is the expensive direction of the pattern's trade-off. Polymorphic operations on elements or another registry-based design may localize the more frequent change better.</details>
- Why must dependency planning remain separate from traversal order? <details><summary>Answer</summary>Discovery order describes how nodes were reached, not which resources must exist before others. A manifest built directly from that order can deploy a database after its dependent compute or mishandle shared nodes and cycles.</details>
