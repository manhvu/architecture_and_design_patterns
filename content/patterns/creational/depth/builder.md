# Builder — Depth

> Main page: [builder](../builder.md).

## Basic Recap

Builder constructs a complex object through a sequence of meaningful steps while
keeping the final representation independent from that assembly process. It is
useful when optional parts, defaults, and validation would otherwise produce a
telescoping constructor or an invalid half-configured object. A director may
reuse a recipe, but clients can also drive the steps directly. The finished
product should be complete; the builder itself is the mutable assembly aid.

## Complex Scenario

A CI service assembles pipeline definitions containing checkout, cache, test,
security-scan, approval, and deployment stages. Different product teams choose
optional stages, while required ordering and environment-specific defaults stay
consistent. A `PipelineBuilder` collects intent and validates dependencies before
producing an immutable definition. Compilation to the CI vendor's YAML happens
only after validation, so construction does not trigger deployments or allocate
runners.

**Edge cases**

- **Ordering:** Deployment depends on tests and approval even if the caller adds
  it first; the builder must either topologically order stages or reject the
  missing predecessor with a useful error.
- **Concurrency:** A cached builder reused across requests can leak one team's
  credentials into another pipeline, so each assembly needs isolated state.
- **Partial failure:** If semantic validation succeeds but artifact generation
  fails, no earlier step should have created remote jobs that require rollback.

Build locally and validate at the boundary; side effects belong to a separate
pipeline submission operation.

**Sketch** (illustrative pseudocode, not runnable):

```text
builder = PipelineBuilder(defaultsFor(team))
builder.checkout(repository)
builder.cache(dependencyLockfiles)
builder.tests(testTargets)
builder.deploy(cluster, requires = [tests, approval])
builder.approval(requiredRole)

definition = builder.build()
# build checks required stages, resolves order, freezes values,
# and performs no network operations
submit(definition)  # separately authorized and observable
```

## Anti-Pattern / Failure Modes

- **Misuse symptom:** A fluent builder becomes a differently spelled constructor
  with one setter per field, while callers can still obtain malformed products.
  Reusing one mutable builder as a singleton is another common failure that
  turns convenience into cross-request corruption.
- **Review signal:** Look for `build` methods with no invariant checks, public
  setters on the supposedly immutable product, and builders retained in fields
  beyond one assembly operation. Tests should cover omitted optional parts and
  contradictory steps, not merely prove that method chaining compiles.