# Builder

## Intent

Assemble a complex product through meaningful steps and validate it at the completion boundary so one assembly process can produce different representations without exposing incomplete products.

## Motivation

A monthly report has a header, a body table, and a footer, rendered as PDF for managers and CSV for analysts. A constructor with ten flags makes calls unreadable, and clients can forget a required part or mutate a report while it is still being assembled. A `ReportBuilder` gives each part a named step, while `build()` checks completeness before returning the finished representation; an optional `ReportDirector` can reuse the same step order for both formats. The outcome is not merely shorter construction syntax: invalid intermediate state stays inside the builder, and changing PDF into CSV does not change the report recipe.

## Structure

**How to read this diagram:** the client supplies a builder and may use a director for a fixed recipe. `ReportBuilder` is the assembly abstraction, concrete builders control representation, and each returns its own validated product.

```mermaid
flowchart LR
  Client["ReportClient<br/>caller"] -->|supplies builder and input| Director["ReportDirector<br/>optional recipe"]
  Client -->|drives custom steps directly| Builder["ReportBuilder<br/>builder abstraction"]
  Director -->|runs header body footer order| Builder
  PdfBuilder["PdfReportBuilder<br/>concrete builder"] -->|implements| Builder
  CsvBuilder["CsvReportBuilder<br/>concrete builder"] -->|implements| Builder
  PdfBuilder -->|builds and validates| PdfReport["PdfReport<br/>product"]
  CsvBuilder -->|builds and validates| CsvReport["CsvReport<br/>product"]
```

- **Client (`ReportClient`)** — chooses a representation and either follows a director's recipe or drives custom steps itself.
- **Director (`ReportDirector`)** — owns reusable ordering, not format-specific rendering or final invariant checks.
- **Builder (`ReportBuilder`)** — defines meaningful assembly steps and the completion contract.
- **Concrete builders** — accumulate representation-specific state and refuse to return an invalid product.
- **Products (`PdfReport`, `CsvReport`)** — are complete outputs whose construction details need not be identical.

## Consequences

- **Benefit:** the same recipe can produce multiple representations, and validation at `build()` prevents consumers from observing malformed intermediate products.
- **Benefit:** optional parts and defaults become named decisions that can be tested independently of rendering.
- **Cost:** builder, director, and product types add machinery that a flat data literal or two-argument constructor would avoid.
- **Boundary:** a builder owns assembly, not execution; remote submission or other side effects need a separately authorized operation after a valid product exists.

## Basic Recap

Builder separates the order and validity of assembly from the final representation. The mutable builder is a temporary workspace, the completed product is the safe handoff, and a director is optional rather than the pattern's defining feature. Use the pattern when construction has meaningful combinations and invariants, not just many fields. Factory Method chooses one collaborator for a workflow, while Prototype starts from an already configured exemplar; neither replaces dependency-aware, step-by-step assembly.

## Complex Scenario

A CI service assembles pipeline definitions containing checkout, cache, test, security-scan, approval, and deployment stages. Different product teams choose optional stages, while required ordering and environment-specific defaults stay consistent. A `PipelineBuilder` collects intent and validates dependencies before producing an immutable definition. Compilation to the CI vendor's YAML happens only after validation, so construction does not trigger deployments or allocate runners.

**Scenario handoff:** `ReportBuilder` corresponds to `PipelineBuilder`, `PdfReport` or `CsvReport` to an immutable `PipelineDefinition`, and the optional report director to a reusable team pipeline recipe. PDF/CSV representation differences become vendor defaults and compilation differences. The runnable examples use this same CI scenario. The new constraint is dependency ordering and side-effect isolation: a report can be rendered locally, whereas a prematurely submitted pipeline can create real jobs.

### Worked build and rejection trace

Start with team `team-a`, repository `repo`, lockfile `lock`, test target `unit`, deployment cluster `cluster-a`, and approver `lead`. The caller records deployment before approval to show that call order need not equal execution order. The normal result contains `checkout, cache, tests, approval, deploy`; the alternative omits approval and must reject the build.

**How to read this diagram:** steps only collect intent. `build()` is the validation and ordering boundary, and only a successful definition crosses into the separate submission operation.

```mermaid
sequenceDiagram
  autonumber
  participant Client as PipelineClient
  participant Builder as PipelineBuilder
  participant Submitter as PipelineSubmitter

  Client->>Builder: new(defaultsFor team-a)
  Client->>Builder: checkout(repo)
  Client->>Builder: cache(lock)
  Client->>Builder: tests(unit)
  Client->>Builder: deploy(cluster-a requires tests and approval)
  Client->>Builder: approval(lead)
  Client->>Builder: build()
  Builder->>Builder: validate dependencies and resolve order
  alt Approval or another predecessor is missing
    Builder-->>Client: error missing dependency for deploy
    Note over Client,Builder: No definition exists and submit is not called
  else All dependencies are present
    Builder-->>Client: PipelineDefinition(checkout cache tests approval deploy)
    Client->>Submitter: submit(definition)
    Submitter-->>Client: submission accepted
  end
```

1. The client creates an isolated builder for `team-a`; no other request shares its stages or credentials.
2. Named steps record checkout, cache, tests, deployment, and approval intent. Recording deployment before approval does not run either stage.
3. `build()` checks predecessors and resolves the executable order rather than trusting method-call order.
4. Without approval, the builder returns a missing-dependency error, yields no definition, and performs no network operation.
5. With every predecessor present, the caller receives the ordered immutable definition. Only then can the separately authorized submitter accept it for execution.

### Edge cases

- **Ordering:** deployment depends on tests and approval even if the caller adds it first; the builder must either topologically order stages or reject the missing predecessor with a useful error.
- **Concurrency:** a cached builder reused across requests can leak one team's credentials into another pipeline, so each assembly needs isolated state.
- **Partial failure:** if semantic validation succeeds but artifact generation fails, no earlier step should have created remote jobs that require rollback.
- **Reuse after completion:** a mutable builder that permits changes after `build()` can invalidate an already returned definition; reject reuse or create a fresh assembly context.

Build locally and validate at the boundary; side effects belong to a separate pipeline submission operation.

**Sketch** (illustrative pseudocode, not runnable):

```text
builder = PipelineBuilder(defaultsFor(team))
builder.checkout(repository)
builder.cache(dependencyLockfiles)
builder.tests(testTargets)
builder.deploy(cluster, requires = [tests, approval])
builder.approval(requiredRole)

result = builder.build()
# build checks required stages, resolves order, freezes values,
# and performs no network operations
if result.isError:
    reportMissingDependency(result.error)
else:
    submit(result.definition)  # separately authorized and observable
```

## When to Use / When Not to Use

Use when:
- An object has optional parts, ordering rules, defaults, or cross-field invariants that must hold before use.
- The same assembly recipe should produce different representations, or callers need custom step sequences without exposing mutable products.
- Construction can remain local and side-effect free until an immutable result is handed off.

Avoid when:
- Objects are flat or fully described by one or two arguments; use a constructor, data literal, or named parameters until real assembly rules emerge.
- The steps have no ordering or validation value and merely rename setters with fluent syntax.
- A ready-made configured instance can be copied safely; Prototype is simpler than replaying assembly, while Factory Method is a better fit when only product selection varies.

## Examples

Links to runnable code (same scenario, four languages):

- `examples/elixir/builder/`
- `examples/dart/builder/`
- `examples/go/builder/`
- `examples/rust/builder/`

Expected outcome: each implementation demonstrates isolated builder state, dependency-aware construction, a successful immutable pipeline definition, rejection of a missing predecessor, and no remote work during `build()`. The valid definitions intentionally differ: some include a cache stage and Rust's succeeds with four stages, while Dart additionally rejects a second build on the same builder. Submission is deferred or reported separately. Output wording, stage counts, and line counts vary by language; the validation and side-effect checkpoints are the contract.

Rendered output and source: [Example Gallery](../../examples/gallery.md#builder).

## Anti-pattern / Failure Mode

- **Misuse:** adding a fluent builder to a flat object whose two optional fields have no ordering or validation rules.
- **Review signal:** callers can obtain malformed products, mutate them after `build()`, or share one mutable builder across requests.

The more damaging failure is allowing assembly to perform the operation it is supposed to describe. A `deploy()` step that immediately creates remote jobs makes later validation unable to prevent side effects and turns ordinary retries into operational risk. Review that every step only records intent, `build()` rejects contradictory or missing dependencies, and submission requires a successful definition. Tests should also cover omitted optional parts, reuse after completion, and concurrent assemblies rather than merely proving that method chaining compiles.

## Related

- [Factory Method](factory-method.md) — chooses one product for a stable workflow rather than guiding multi-step assembly.
- [Prototype](prototype.md) — clones a tuned exemplar instead of constructing a fresh product through steps.
- [Order Pipeline](../../practice/order-pipeline.md) — separates order assembly from payment variants and later execution concerns.

## Exercise

1. Add a summary step that counts report rows without breaking existing builders, using a default implementation where appropriate. Verify PDF and CSV both receive the summary and that omitting required body data still prevents `build()` from returning a report.
2. In one CI example, add security scanning between tests and approval, then request deployment without that scan. Prove that the missing stage is rejected before submission; after adding it, verify dependency order and confirm that no remote call occurs during construction.

## Self-check

- Why should the director not be responsible for all completeness checks? <details><summary>Answer</summary>A director may be absent for custom assembly, and it may not know representation-specific invariants. The builder's completion boundary must enforce validity for every path that can produce a product.</details>
- A builder method named `deploy()` creates a runner immediately. What design boundary has been lost? <details><summary>Answer</summary>Assembly and execution have been combined, so a later validation error cannot undo the remote effect. Record deployment intent in the builder and submit only the validated definition through a separate operation.</details>
- Two optional fields have no interaction and no required order. Why is a constructor usually better? <details><summary>Answer</summary>There is no assembly process or invariant for a builder to protect, so extra builder and completion machinery adds indirection without improving safety or expressiveness.</details>
