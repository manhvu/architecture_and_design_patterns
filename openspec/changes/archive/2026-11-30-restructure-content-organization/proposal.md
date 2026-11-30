# Proposal

## Why

Learners face three overlapping entry points (`README.md`, `index.md`, `docs/index.md` symlink), symlinked mirror trees (`patterns/`, `architecture/`, `practice/`, `principles/` → `content/` plus `docs/` symlinks), and duplicated guidance (root index vs. category READMEs vs. `docs/SUMMARY.md` vs. `guides/selection.md`). Principles overlap architecture content (Hexagonal/Clean/Onion and CQRS/Event Sourcing appear in both), and per-item explanations are uneven — principles average ~10 lines each while patterns and architecture pages follow different templates. A single reorganization with one enriched explanation standard makes the repo easy to follow without losing existing coverage.

## What Changes

- Establish `content/` as the single source of truth; convert root `patterns/`, `architecture/`, `practice/`, `principles/` symlinks and `docs/` symlinks into an explicit, documented mapping (no silent duplicate trees).
- Unify entry points: one root landing (`README.md` + `index.md` alignment) that routes to three pillars — design patterns, architecture (application/system), principles — plus practice and guides, replacing the current divergent Layout sections.
- Deduplicate navigation: single category overviews, single comparison/decision guides per pillar, single `docs/SUMMARY.md` generated from (or strictly mirroring) the unified index; fix `guides/selection.md` to cover all three pillars instead of patterns-only.
- Resolve principles↔architecture overlap: keep canonical pages in one place with explicit cross-links (e.g. architecture pages canonical for Hexagonal/Clean/Onion/CQRS; principles entries reference them instead of re-teaching).
- Introduce one enriched explanation standard applied to every pattern, architecture, and principle item (intent/definition, motivation, structure, consequences/trade-offs, when-to-use/not, example, anti-pattern, related, exercise/self-check where applicable), and backfill thin entries.
- Preserve all 23 patterns, 13 architecture pages, depth layers, 110 principles, 6 capstones, and 4-language examples; no content deletions without redirect/mapping. **BREAKING**: entry URLs and file paths change; old symlink paths are removed or replaced with redirects and `docs/SUMMARY.md` is restructured.

## Capabilities

### New Capabilities
- `content-organization`: unified information architecture, single-source layout, entry routing, dedup/redirect rules, and SUMMARY conformance.
- `explanation-standard`: enriched per-item explanation format and backfill bar for patterns, architecture pages, and principles.

### Modified Capabilities
- `study-navigation`: root index and learning-path requirements change from "README links all patterns" to unified three-pillar landing with no duplicate indexes and no dead links after path moves.
- `architecture-navigation`: two-track index requirements change to single architecture overview under the unified landing, shared comparison/decision guide, and updated link targets.
- `engineering-principles`: per-category layout and entry-format requirements change to deduplicated coverage (no re-teaching of architecture patterns) and enriched entries per `explanation-standard`, keeping the 110-count while fixing overlaps.

## Impact

- Affected content: `README.md`, `index.md`, `content/**`, `guides/selection.md`, `docs/SUMMARY.md`, `book.toml` nav, root symlinks (`patterns`, `architecture`, `practice`, `principles`), `docs/` symlinks.
- Affected specs: `study-navigation`, `architecture-navigation`, `engineering-principles` (deltas) plus two new specs; `pattern-catalog`, `system-architecture`, `application-architecture`, `docs-site-config` remain valid and are referenced, not rewritten.
- Tooling/site: mdBook build (`make docs-build`/`docs-serve`), GitHub Pages workflow, link checks, and `site/` output paths shift with new nav; examples (`examples/elixir|dart|go|rust`) untouched.
