# Proposal

## Why

The 92 runnable examples are minimal one-shot scripts that print a single happy path, while each pattern page documents a richer complex scenario with edge cases (concurrency, retries, partial failure). Learners therefore cannot see the documented edge cases in code. Separately, the docs site only links to source folders, so web readers have no rendered view of the examples or their output.

## What Changes

- Enrich every example under `examples/<lang>/<pattern>/` (23 patterns × 4 languages) to implement the pattern page's complex scenario, including at least two documented edge cases, while keeping each example runnable and role-mapped.
- Update expected-outcome lines on pattern pages where the enriched example's output changes.
- Add a generator that renders example source and captured run output into an HTML gallery page shipped with the docs site.
- Link the gallery from the root landing, mdBook `SUMMARY.md`, and the pattern Examples sections.
- Add a build target (and CI step) so the gallery stays in sync with examples.

## Capabilities

### New Capabilities

- `example-gallery`: Generated HTML gallery of all pattern examples (source + captured output), reachable from the docs site navigation.

### Modified Capabilities

- `interactive-examples`: Examples now demonstrate the complex scenario and its edge cases instead of staying minimal; role-mapping and runnability requirements remain.

## Impact

- Code: all files under `examples/` (92 entry files plus possible per-language helpers); a new generator script and Makefile target; CI workflow update.
- Docs: one new gallery page and `SUMMARY.md` entry; pattern pages' "Expected outcome" lines may be revised.
- Specs: new `example-gallery` spec; delta on `interactive-examples`.
- Risk: large surface (92 examples) — phased verification per language keeps it tractable; scope stays limited to enriching existing scenarios, not new patterns.