# Proposal

## Why

The existing 23-pattern resource and 13-pattern architecture tutorial teach single-pattern basics. Architects need deeper, work-like scenarios that combine patterns, expose failure modes, and rehearse real trade-offs. This enrichment adds complex examples and practice without expanding the pattern list.

## What Changes

- Add an enrichment layer per existing pattern (GoF + architecture) in new sibling sections/files, keeping the original pages intact.
- Per-pattern depth (language-agnostic): a basic scenario recap, a complex scenario with edge cases (concurrency, retries, ordering, memory pressure, partial failure), and an anti-pattern / failure-mode section.
- Capstone exercises that combine several patterns end-to-end (e.g., order processing using Strategy + Observer + Command; modular monolith + event-driven + CQRS read path), each with a scenario brief, constraint list, and a self-check rubric.
- Practice format follows user choices: mixed depth — complex runnable-scenario prose and walkthroughs, language-agnostic pseudocode sketches, no new 4-language runnable matrix; capstones included.
- Navigation update: enrichment index, links from root README and `architecture/README.md`, plus capstone track grouping.

## Capabilities

### New Capabilities

- `pattern-depth-enrichment`: Layered basic → complex → anti-pattern content per GoF pattern with work-like edge cases and language-agnostic sketches.
- `architecture-depth-enrichment`: Layered scenario and failure-mode content per architecture pattern with walkthroughs and topology trade-offs.
- `capstone-practice`: Multi-pattern capstone exercises with briefs, constraints, and rubrics combining design and architecture patterns.

### Modified Capabilities

None — `openspec/specs/` is empty; the two prior changes are complete but not archived.

## Impact

- Additive only: new files under `patterns/*/depth/` or `*.depth.md` style, `architecture/*/depth/`, and `practice/` for capstones.
- No runnable language matrix added; pseudocode only, so no toolchain changes.
- Root README and `architecture/README.md` gain links to the enrichment layer.
