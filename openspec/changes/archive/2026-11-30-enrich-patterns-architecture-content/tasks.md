# Tasks

## 1. Scaffold and templates

- [x] 1.1 Create `patterns/{creational,structural,behavioral}/depth/`, `architecture/application/depth/`, `architecture/system/depth/`, `practice/` and a shared depth page template and verify directories and template exist.
- [x] 1.2 Add `practice/README.md` capstone index skeleton and `architecture/README.md` enrichment links stub and verify files exist with placeholder sections.

## 2. GoF depth pages

- [x] 2.1 Author depth pages for the 5 creational patterns (basic recap, complex scenario with 2 edge cases + pseudocode, anti-pattern section) and verify all 5 match the template.
- [x] 2.2 Author depth pages for the 7 structural patterns and verify edge cases and misuse signals are present per page.
- [x] 2.3 Author depth pages for the 11 behavioral patterns and verify all match the template and include non-runnable sketches.

## 3. Architecture depth pages

- [x] 3.1 Author depth pages for the 6 application patterns with Mermaid topology + failure walkthrough and verify constraint-based use/avoid guidance.
- [x] 3.2 Author depth pages for the 7 system patterns with failure/scaling walkthroughs and verify each includes topology and trade-off mapping.

## 4. Capstone practice

- [x] 4.1 Author at least 6 capstones spanning design-only, architecture-only, and mixed tracks with brief, constraints, required patterns (>=3), and rubric and verify all sections present.
- [x] 4.2 Complete `practice/README.md` index linking all capstones with track labels and verify links resolve.

## 5. Navigation and verification

- [x] 5.1 Link enrichment layer from root README and `architecture/README.md` and verify every depth page is reachable from its category.
- [x] 5.2 Run full link check across root README, architecture README, practice index, and all depth pages and verify zero dead links.
- [x] 5.3 Run `openspec validate "enrich-patterns-architecture-content" --json` and verify the change passes.
