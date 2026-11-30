# Builder

## Intent

Assemble a complex thing step by step through a guided sequence so the same steps can yield different results.

## Motivation

A monthly report has a header, a body table, and a footer, rendered as PDF for
managers and CSV for analysts. A constructor with ten flags becomes unreadable
and half-built reports slip through. A builder exposes one step per part and a
final check that refuses incomplete reports, while a director reuses the same
step order for each format.

## Structure

```mermaid
flowchart LR
  Client --> Director[Report Director]
  Director --> Builder[Report Builder]
  Builder --> PDF[PDF Report Builder]
  Builder --> CSV[CSV Report Builder]
  PDF --> Product[Finished Report]
  CSV --> Product
```

- Director — runs the fixed step order without knowing the format.
- Builder — step contract (add header, body, footer) plus finish check.
- Concrete builders — PDF and CSV builders producing their own product.
- Product — the validated report.

## Consequences

- Benefit: step reuse plus validation; new formats add a builder, not new branching.
- Cost: extra types for simple objects; overkill when two fields suffice.

## When to Use / When Not to Use

Use when:
- An object needs several ordered parts, variants, or validation before use.

Avoid when:
- Objects are flat or fully described by one or two arguments.

## Examples

- `examples/elixir/builder/`
- `examples/dart/builder/`
- `examples/go/builder/`
- `examples/rust/builder/`

Expected outcome: building a monthly report prints header + rows + footer lines for the chosen format.

## Anti-pattern / Failure Mode

- Misuse: A builder for a flat object with two optional fields and no validation.
- Review signal: Build steps that can run in any order with no final check — a plain constructor would do.
- See [depth](depth/builder.md) for edge cases and failure walkthrough.

## Related

- [Factory Method](factory-method.md) — product choice vs ordered assembly.
- [Prototype](prototype.md) — clone a tuned example vs build step by step.
- [Order Pipeline](../../practice/order-pipeline.md) — builder separates order assembly from payment variants.

## Exercise

Add a summary step that counts rows. Leave existing builders compiling by defaulting the step.

## Self-check

- Who enforces completeness? <details><summary>Answer</summary>The builder's finish step — director runs steps, builder validates.</details>
- Builder vs Factory Method? <details><summary>Answer</summary>Builder assembles one complex object over steps; Factory Method picks which single product to return.</details>
