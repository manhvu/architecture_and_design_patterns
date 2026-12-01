# Proposal

## Why

The study catalog has grown quickly (23 pattern pages, 13 architecture pages, 110 principles, 6 capstones, 4-language examples) across several incremental changes. Pages now follow different vintages of the templates, with uneven depth, inconsistent cross-links, and unverified examples. A single systematic review is needed to bring all content to one quality bar before further expansion.

## What Changes

- Audit every page under `content/patterns/`, `content/architecture/`, `content/principles/`, `content/practice/` plus `guides/` for template compliance, broken links, and stale references to moved paths.
- Fix editorial issues: typos, grammar, heading order, Mermaid validity, consistent terminology, and uniform Related/Exercise/Self-check blocks.
- Verify technical accuracy: intents, trade-offs, when-to-use/avoid guidance, failure-mode advice, and cross-pillar links (no contradictory recommendations).
- Verify all runnable examples under `examples/<lang>/<pattern>/` compile/run and match the documented expected outcome; fix drift between prose and code.
- Apply minimal structural improvements only where a page misses required template sections or buries the learning flow — no new pillars, no new patterns, no framework changes.
- Record residual risks and follow-ups instead of expanding scope (e.g., items needing new diagrams or new capstones).

## Capabilities

### New Capabilities

- `content-quality-review`: Quality bar and acceptance criteria for reviewed study content — what "reviewed" means across editorial, technical, structural, and example dimensions, and how completion is verified per pillar.

### Modified Capabilities

- None. Existing specs (`pattern-catalog`, `explanation-standard`, `pattern-depth-enrichment`, `architecture-depth-enrichment`, `engineering-principles`, `interactive-examples`, `capstone-practice`, `content-organization`, etc.) already define required content shape; this change brings content into compliance without changing those requirements.

## Impact

- Content only: markdown under `content/` and `guides/`; no changes to `run.sh`, `Makefile`, `site/`, `docs/` config, or example toolchains except minimal fixes to keep examples runnable.
- Specs: adds one new `content-quality-review` spec as the review contract; no modifications to existing specs.
- Risk: large surface (60+ pages + 92 examples) — phased verification per pillar keeps review tractable; scope is explicitly limited to polish/correct/align, not new material.
