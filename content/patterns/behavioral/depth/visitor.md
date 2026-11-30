# Visitor — Depth

> Main page: [visitor](../visitor.md).

## Basic Recap

Visitor adds an operation over a stable set of element types without placing
that operation in every element class. Elements accept a visitor and dispatch to
the method for their concrete type, while a visitor accumulates or returns the
operation's result. This is useful when new analyses are common but new element
kinds are rare. Adding an element kind still requires updating every concrete
visitor, which is the pattern's central trade-off.

## Complex Scenario

An infrastructure configuration model has stable nodes for compute, database,
queue, and network resources. Separate visitors validate security policy,
estimate monthly cost, and generate an execution manifest without turning each
resource class into a home for all three concerns. A validation visitor returns
structured findings attached to resource paths, while the cost visitor combines
usage context with node attributes. The resource graph stays independent of the
reporting and policy tools built over it.

**Edge cases**

- **Ordering:** A manifest visitor must honor dependencies between resources
  rather than treating traversal order as deployment order; dependency analysis
  belongs in the operation or an earlier plan.
- **Partial failure:** One malformed resource should produce a located finding
  and let validation continue where safe, instead of losing all other errors to
  the first exception.
- **Memory pressure:** Reusing one visitor across large graphs can retain every
  intermediate result, so accumulation needs bounded output or streaming.
- **Concurrency:** A mutable visitor instance cannot be shared by simultaneous
  analyses unless its accumulation is isolated per traversal.

Traversal control and operation logic should be separated enough to handle
cycles or shared nodes without duplicating policy code.

**Sketch** (illustrative pseudocode, not runnable):

```text
SecurityValidator.visitDatabase(node, path):
    if node.publiclyReachable and not node.explicitlyApproved:
        findings.add(path, PUBLIC_DATABASE)
    for child in node.children:
        child.accept(this, path.extend(child.name))

Analyze.run(root):
    validator = SecurityValidator(findings = StreamSink(limit))
    traversal.walkOnce(root, validator)  # visited identity set prevents cycles
    return validator.findings.summary()
```

## Anti-Pattern / Failure Modes

- **Misuse symptom:** The element hierarchy changes weekly, forcing edits to a
  dozen visitors, or visitors use type tests because elements lack proper double
  dispatch. Visitors that mutate resources while validating also blur analysis
  with transformation and make results traversal-dependent.
- **Review signal:** Look for empty visit methods added just to compile after a
  new node type, huge visitors handling unrelated operations, and shared mutable
  accumulators. If new element kinds are more frequent than new operations,
  ordinary polymorphic methods on the elements usually create less churn.