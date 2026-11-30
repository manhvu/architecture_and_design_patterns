# Tasks

## 1. Templates and documentation baseline

- [x] 1.1 Update `content/patterns/TEMPLATE.md` to require `## Complex Scenario` and an expanded `## Anti-Pattern / Failure Mode` section, remove the instruction to link to `depth/<pattern>.md`, and verify the template contains no `depth/` references.
- [x] 1.2 Update `content/architecture/TEMPLATE.md` to require `## Complex Scenario` and merged failure-mode/trade-off content, remove the instruction to link to `depth/<pattern>.md`, and verify the template contains no `depth/` references.
- [x] 1.3 Update `content/MAPPING.md` so depth pages are recorded as merged into standard pages rather than supplements, and verify the mapping describes the removal and replacement.

## 2. Merge GoF pattern depth content

- [x] 2.1 Merge the five creational depth pages into their standard pages, preserving complex scenarios, edge cases, pseudocode, and expanded anti-patterns, and verify each standard page contains `## Complex Scenario` plus an expanded anti-pattern section with no `See [depth]` link.
- [x] 2.2 Merge the seven structural depth pages into their standard pages using the same merge rules, and verify each standard page contains `## Complex Scenario` and an expanded anti-pattern section.
- [x] 2.3 Merge the eleven behavioral depth pages into their standard pages using the same merge rules, and verify each standard page contains `## Complex Scenario` and an expanded anti-pattern section.

## 3. Merge architecture depth content

- [x] 3.1 Merge the six application architecture depth pages into their standard pages, preserving topology diagrams, walkthroughs, edge cases, and constraint tables, and verify each standard page contains `## Complex Scenario` and merged failure-mode/trade-off content.
- [x] 3.2 Merge the seven system architecture depth pages into their standard pages using the same merge rules, and verify each standard page contains `## Complex Scenario` and merged failure-mode/trade-off content.

## 4. Remove depth references and navigation

- [x] 4.1 Remove `depth/` links and references from standard pages, category READMEs, `architecture/README.md`, root `README.md`, and `index.md`, and verify `grep -R "depth/"` finds no live content links outside `openspec/` and the mapping note.
- [x] 4.2 Remove all `### ... Depth` subsections from `docs/SUMMARY.md`, and verify it lists each of the 23 pattern and 13 architecture standard pages exactly once with no `depth/` paths.
- [x] 4.3 Delete `patterns/*/depth/`, `architecture/*/depth/`, and `content/patterns/DEPTH-TEMPLATE.md`, and verify those paths no longer exist.

## 5. Verification

- [x] 5.1 Run a repository link and navigation check, and verify there are zero broken links and no orphaned depth pages.
- [x] 5.2 Run `openspec validate --change "merge-depth-parts-to-standard-parts"` and verify validation passes.

## Workflow follow-up

- Archive the change after review requirements are satisfied.
- Verify the archived result.
