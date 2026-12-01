# Tasks

## 1. Baseline and review harness

- [x] 1.1 Inventory all pages under `content/` and `guides/` plus `examples/<lang>/<pattern>/` and verify the file list matches `content/MAPPING.md` and `docs/SUMMARY.md` with no unlisted files.
- [x] 1.2 Pin toolchain versions (`elixir --version`, `dart --version`, `go version`, `cargo --version`) and verify `run.sh` smoke run on one pattern succeeds before the sweep.
- [x] 1.3 Create the per-page review checklist from `specs/content-quality-review/spec.md` (editorial, template, accuracy, examples, links, scope) and verify each item maps to one spec requirement.

## 2. Pattern pages review (23 patterns)

- [x] 2.1 Review 5 creational pages against pattern template order and fix headings, Mermaid validity, and terminology, verifying heading-order check passes per page.
- [x] 2.2 Review 7 structural pages the same way and verify each has benefit, cost, use-when, avoid-when, anti-pattern with review signal, and cross-pillar Related links.
- [x] 2.3 Review 11 behavioral pages the same way and verify each Complex Scenario has two edge cases plus pseudocode sketch and each Self-check has collapsed answers.
- [x] 2.4 Verify technical accuracy of all 23 pattern pages (intent, trade-offs, failure advice, Elixir/OTP adaptation notes) and verify no guidance contradicts its linked canonical page.

## 3. Architecture pages review (13 pages)

- [x] 3.1 Review 6 application pages against architecture template and verify each has Intent, When-It-Helps signals, Mermaid structure, numbered Rules, snippet, recap, complex scenario, trade-offs, avoid-when, failure mode, and Related Patterns.
- [x] 3.2 Review 7 system pages the same way and verify each complex scenario has a topology diagram plus a failure or scaling walkthrough with edge cases.
- [x] 3.3 Verify decision guidance consistency between architecture pages, `guides/selection.md` §2, and overlapping principle summaries, verifying linked pairs recommend the same use/avoid conditions.

## 4. Principles review (11 files, 110 principles)

- [x] 4.1 Review `solid.md`, `general-design.md`, `architecture.md`, and `distributed-systems.md` entries for definition, rationale, example, anti-pattern, and related links, verifying each entry has all five elements in original wording.
- [x] 4.2 Review `performance.md`, `security.md`, `testing.md`, `api.md`, `development.md`, `functional.md`, and `beam-otp.md` the same way and verify disambiguation notes and canonical links exist for overlapping topics.
- [x] 4.3 Verify principles cross-links resolve and overlap summaries point to canonical architecture pages rather than re-teaching, verifying link check passes for all touched files.

## 5. Practice capstones and guides review

- [x] 5.1 Review 6 practice capstones for brief, constraints, required patterns with WHY, solution sketch, and objective rubric, verifying each rubric criterion states observable pass/fail.
- [x] 5.2 Review `guides/selection.md`, `guides/CONTRIBUTING.md`, and `guides/github-pages.md` for broken links, stale paths, and consistency with `content/MAPPING.md`, verifying every internal link resolves.
- [x] 5.3 Verify `README.md`, `index.md`, category READMEs, and `docs/SUMMARY.md` list every canonical page exactly once under matching headings, verifying SUMMARY mirrors the unified landing.

## 6. Examples sweep, final verification, and follow-ups

- [x] 6.1 Run all 92 examples via documented commands and fix drift so each prints its documented outcome, verifying `run.sh all` (or per-lang equivalents) passes.
- [x] 6.2 Run full link, heading-order, and Mermaid render checks across `content/` and `guides/` and verify zero 404s and zero render errors remain.
- [x] 6.3 Record out-of-scope gaps as an explicit follow-ups note and verify no new pillars, patterns, or frameworks were introduced in the diff.
