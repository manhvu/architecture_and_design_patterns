# Template Method

## Intent

Fix the skeleton of an algorithm in a base unit and let subclasses vary only specific steps.

## Motivation

Monthly reports export through identical steps — fetch data, format it, save the file — but CSV and PDF format differently. Copying the whole pipeline per format duplicates fetch and save and lets them drift. A base exporter that owns the step order and leaves only the format step open keeps one pipeline with two interchangeable endings.

## Structure

```mermaid
flowchart LR
  Base[Report Base] --> Fetch[fetch data]
  Fetch --> Format[format - varies]
  Format --> Save[save file]
  Format --> CSV[CSV Export]
  Format --> PDF[PDF Export]
```

- Abstract base (Report) — owns the template: the fixed step order and shared steps.
- Primitive step (format) — the one step subclasses override.
- Concrete exports (CSV, PDF) — fill in only the varying step.

## Consequences

- Benefit: shared steps are written once; the step order is enforced so variants cannot skip stages.
- Cost: the base dictates structure — an odd variant that needs a different order fights the template (consider Strategy instead).

## When to Use / When Not to Use

Use when:
- Several variants share the same step order and differ in one or two steps.
- You want the framework to enforce the pipeline while users plug in details.

Avoid when:
- Variants need different step orders or wholly different flows — prefer Strategy or composition.

## Examples

- `examples/elixir/template-method/`
- `examples/dart/template-method/`
- `examples/go/template-method/`
- `examples/rust/template-method/`

Expected outcome: CSV and PDF exports each print their shared steps with their own format stage.

## Anti-pattern / Failure Mode

- Misuse: A skeleton with every step overridable — subclasses can break the invariant.
- Review signal: Deep template hierarchies where the fixed part keeps changing.
- See [depth](depth/template-method.md) for edge cases and failure walkthrough.

## Related

- [Strategy](strategy.md) — subclass the step vs inject it.
- [Report Generator](../../practice/report-generator.md) — template isolates report jobs across workers.
- [Composition over Inheritance](../../principles/general-design.md#12-composition-over-inheritance) — prefer injection when the skeleton churns.

## Exercise

Add an HTML exporter that varies only the format step. Then try adding one that also needs an extra "chart" step — note where the template resists and what you would change.

## Self-check

- Who controls the step order? <details><summary>Answer</summary>The base template method — subclasses fill steps but never reorder them.</details>
- What may a subclass change? <details><summary>Answer</summary>Only the designated primitive steps (here: format); shared steps stay inherited untouched.</details>
- Template Method vs Strategy: what differs? <details><summary>Answer</summary>Template fixes the skeleton and varies steps by inheritance; Strategy swaps the whole step by delegation at runtime.</details>
