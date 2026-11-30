# Tasks

## 1. Inventory and single-source mapping

- [x] 1.1 Inventory all markdown under `content/`, root symlinks, `docs/` symlinks, and `docs/SUMMARY.md` entries, and verify the file list matches the counts (23 patterns, 13 architecture + depth, 110 principles, 6 practice) with orphans listed
- [x] 1.2 Add `content/MAPPING.md` declaring every root and `docs/` symlink target plus moved-path redirects, and verify `ls -la` and `find docs -type l` output matches the mapping
- [x] 1.3 Document the mapping in the root README header and verify the documented `ls`/`find` commands run as written

## 2. Unified landing and site navigation

- [x] 2.1 Rewrite `README.md` and `index.md` to one shared pillar order (Patterns → Architecture → Principles → Practice → Guides) with identical headings and link targets, and verify by diffing nav sections and checking every link resolves
- [x] 2.2 Restructure `docs/SUMMARY.md` to mirror the unified landing (each canonical page exactly once under matching pillar headings), and verify with a content-list vs SUMMARY completeness check plus `make docs-build`
- [x] 2.3 Align per-category overviews (`content/patterns/*/README.md`, `content/architecture/README.md`, `content/principles/README.md`, `content/practice/README.md`) to link back to the landing with no competing indexes, and verify no duplicate full indexes remain

## 3. Guide unification and overlap resolution

- [x] 3.1 Expand `guides/selection.md` into one unified selection file with three sections (patterns, architecture decision, principles usage) reusing existing comparison tables, and verify each section routes to 2–3 candidates with WHEN-to-choose rules
- [x] 3.2 Convert principles entries overlapping architecture (Hexagonal/Clean/Onion/CQRS/Event Sourcing) to summary-plus-canonical-link per the canonical-place rule, and verify no full duplicate treatment remains via cross-pillar search
- [x] 3.3 Disambiguate near-duplicate principles (e.g. Fault Isolation #49 vs #102, Least Privilege vs Least Common Mechanism) with distinct titles and cross-links while keeping the 110 count, and verify the count and headings check passes

## 4. Explanation standard and backfill

- [x] 4.1 Publish the shared explanation shape (Intent/Definition → Motivation → Structure → Rules/Roles → Trade-offs → When-to-Use/Not → Example → Anti-pattern → Related → Exercise/Self-check where required) as template headers, and verify two sample pages per pillar conform
- [x] 4.2 Backfill thin principle entries thinnest-first (testing, api, security, development files first) to the shared shape without losing coverage, and verify section-presence check passes on all 110 entries
- [x] 4.3 Extend pattern and architecture pages missing shared slots and add cross-pillar Related links, keeping `— Depth` pages distinct (Basic Recap + Complex Scenario + edge cases with back-link), and verify template conformance on all 23 patterns and 13 architecture pages
- [x] 4.4 Update `guides/CONTRIBUTING.md` with the shared shape and canonical-place rule, and verify a dry-run review of one new-page contribution follows the checklist

## 5. Integration verification

- [x] 5.1 Run full link check over landing, guides, SUMMARY, and cross-links including redirect mapping, and verify zero 404s
- [x] 5.2 Run `make docs-build` and `make docs-serve` smoke check (search returns pattern/architecture/principle names, Mermaid renders), and verify build succeeds without errors
- [x] 5.3 Run before/after coverage gate (pattern/architecture/principle/practice counts, diagrams, 4-language example links) and verify counts are unchanged or higher with no orphan pages
