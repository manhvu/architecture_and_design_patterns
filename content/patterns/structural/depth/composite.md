# Composite — Depth

> Main page: [composite](../composite.md).

## Basic Recap

Composite represents individual objects and groups of objects behind one common
component interface. Clients perform an operation on a whole structure without
constantly testing whether they hold a leaf or a container. A composite typically
forwards work to its children and combines their results. The model fits true
whole-part hierarchies; shared children, cycles, and cross-links need additional
rules rather than pretending every graph is a tree.

## Complex Scenario

A CI runner models a pipeline as stages, sequential groups, and parallel groups.
The scheduler can request execution, cancellation, or a status summary through
the same `PipelineComponent` interface at any depth. Leaves run individual jobs,
while composites coordinate their children and reduce job outcomes into a group
outcome. This lets a nested optional test suite behave like any other stage from
the scheduler's perspective.

**Edge cases**

- **Ordering:** Sequential groups must stop or continue after failure according
  to an explicit policy, while dependency links between branches must not be
  mistaken for ordinary parent-child containment.
- **Concurrency:** Parallel groups need bounded fan-out and cancellation that
  reaches running descendants without corrupting the shared result reducer.
- **Partial failure:** A group with cancelled, failed, and successful children
  must preserve each outcome instead of returning an ambiguous single failure.

Traversal needs a visited set if the configuration format permits reused nodes;
otherwise a cycle turns one uniform call into unbounded recursion.

**Sketch** (illustrative pseudocode, not runnable):

```text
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

## Anti-Pattern / Failure Modes

- **Misuse symptom:** Leaf classes inherit meaningless child-management methods,
  or every caller still downcasts components to discover what they can do. A
  composite is also misused when a many-to-many dependency graph is forced into
  a parent-child tree to obtain recursive convenience.
- **Review signal:** Look for `isGroup` branches in client code, empty add/remove
  implementations on leaves, and recursive operations with no cycle or depth
  protection. Production traces that lose child failures behind one group error
  indicate that uniform treatment has erased necessary diagnostic detail.