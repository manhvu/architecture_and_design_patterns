# Design

## Context

See `proposal.md` Why for motivation. Current state (observed 2026-11-30):
- `content/` holds all authoring (`patterns/` 51 files, `architecture/` 13+13 depth, `practice/` 6+index, `principles/` 11+index); root `patterns|architecture|practice|principles` and `docs/{patterns,architecture,practice,principles,examples,guides,index.md}` are symlinks, but this is undocumented and `README.md` vs `index.md` Layout sections already diverge (content-style vs legacy root-style paths).
- Entry duplication: root landing, per-category READMEs, `guides/selection.md` (patterns-only), architecture README comparisons+decision guide, `docs/SUMMARY.md` (hand-maintained, ~100 entries).
- Overlap: principles #23–25 (Hexagonal/Clean/Onion) and #51–52 (CQRS/Event Sourcing) re-teach `content/architecture/*`; `Fault Isolation` appears as both #49 and #102; `Least Privilege` (#18) vs `Least Common Mechanism` (#68) and similar near-duplicates lack disambiguation.
- Explanation unevenness: patterns follow `content/patterns/TEMPLATE.md`, architecture follows `content/architecture/TEMPLATE.md`, principles average ~10 lines per entry (60–228 lines per file for 8–19 principles). Depth pages (`*/depth/*`) are distinct (complex scenario + edge cases + anti-pattern) and must be kept, not merged.
- Specs: see `specs/content-organization/spec.md`, `specs/explanation-standard/spec.md`, and deltas for `study-navigation`, `architecture-navigation`, `engineering-principles`.

## Goals / Non-Goals

**Goals:**
- One documented single-source layout with a verified symlink/mapping table and one unified landing.
- One canonical comparison/decision guide per pillar and one SUMMARY structure matching the landing.
- One shared explanation shape with a measurable backfill bar and canonical-place rule for overlaps.

**Non-Goals:**
- Rewriting example code (`examples/elixir|dart|go|rust`) or changing runnable behavior — examples are linked, not edited.
- Changing mdBook toolchain (`book.toml`, `mdbook-mermaid`, Pages workflow) beyond nav paths.
- Adding new patterns, principles, or capstones; counts stay 23 / 13 / 110 / 6.

## Decisions

### 1. Keep `content/` canonical; document symlinks instead of deleting them day one
Keep `content/**` as authoring truth; keep root and `docs/` symlinks during the move but add a `content/MAPPING.md` (or header block in root README) declaring each link target. Alternative considered: delete symlinks and move everything to root — rejected because `book.toml src=docs` plus `docs/` symlinks already build correctly and external links target both forms; silent deletion would 404 bookmarks.
Rationale: explicit mapping makes duplication visible and lets link checks verify it before any path is removed.

### 2. Unified landing = `README.md` and `index.md` share one pillar order
Single order: Patterns → Architecture (application/system) → Principles → Practice → Guides, each with one-line scope, study order, and guide links. `README.md` keeps GitHub chrome (badges, run instructions); `index.md` keeps site chrome, but headings, order, and link targets are identical. Alternative: separate GitHub vs site landings — rejected because that is the current divergence source.
Rationale: one order to memorize; diff check (`README` vs `index` nav sections) becomes the conformance test.

### 3. Canonical-place rule with summary-plus-link (not deletion)
Architecture pages stay canonical for Hexagonal/Clean/Onion/CQRS/Event Sourcing/EDA; principles entries #23–25, #51–52 shrink to rule + trade-off + link. True duplicate `Fault Isolation` (#49 vs #102): keep both numbers (stable numbering) but disambiguate titles (e.g. distributed vs BEAM supervision) and cross-link. Alternative: renumber to 109 — rejected because it breaks existing references and the 110-count contract.
Rationale: preserves numbering and coverage while removing full re-teaching.

### 4. Shared explanation shape = superset of the two existing templates
Base order: Intent/Definition → Motivation → Structure (Mermaid) → Rules/Roles → Consequences/Trade-offs → When-to-Use / When-Not-to-Use → Example → Anti-pattern/Failure modes → Related (cross-pillar links) → Exercise/Self-check (where pillar requires it). Patterns and architecture pages gain missing slots; principles gain structure diagrams only where they clarify (not mandatory per entry). Alternative: force diagrams on all 110 principles — rejected as noise for non-structural rules.
Rationale: superset means existing pages extend rather than rewrite; reviewers check for presence/order, not prose style.

### 5. SUMMARY stays hand-maintained but generated-checked
Keep hand-edited `docs/SUMMARY.md` (mdBook requires it) but add a check script (list `content/**/*.md` vs SUMMARY entries) run in CI/link-check. Alternative: generate SUMMARY from filesystem — rejected because pillar grouping and study order need curation.
Rationale: curation with a completeness gate prevents orphan pages without losing order control.

### 6. Backfill order: navigation first, then overlaps, then enrichment
Order: (a) landing + mapping + SUMMARY, (b) selection/decision guide unification + overlap summaries, (c) thin-entry enrichment thinnest-first (testing/api/security/development ~60–96 lines files first). Alternative: enrich content first — rejected because new prose would land on pages that then move.
Rationale: moves are breaking; prose added after moves avoids rework.

## Risks / Trade-offs

- [Path churn breaks bookmarks and site search index] → Ship mapping/redirect table with the move; keep symlinks until link check is green, then remove in a follow-up.
- [110-count vs dedup conflict: fixing duplicates looks like coverage loss] → Keep numbering stable; disambiguate titles and count summaries as entries; before/after count gate in tasks.
- [Enrichment bloat: uniform shape makes short principles overly long] → Diagrams optional for principles; bar is completeness of required sections, not word count.
- [SUMMARY drift returns] → Completeness check script; any new `content/` file without a SUMMARY entry fails review.
- [Depth vs main confusion: readers can't tell recap from canonical] → Depth pages keep `— Depth` title, `Basic Recap` + `Complex Scenario` + edge-case shape, and a header link back to the main page.

## Migration Plan

1. Land mapping + unified landing + SUMMARY + unified selection/decision guides; run link check and mdBook build (`make docs-build`).
2. Apply overlap summaries with cross-links; verify 23/13/110/6 counts and no full duplications.
3. Enrich thin entries pillar by pillar; re-run template conformance + build.
4. Rollback: revert is file-scoped (each pillar in its own commit); symlinks retained until final removal step, so old paths resolve during review.

## Open Questions

- None blocking specs or task breakdown. Follow-up for implementation: whether `guides/selection.md` becomes three per-pillar files or one unified file with three sections (either satisfies the specs; tasks propose one unified file first).
