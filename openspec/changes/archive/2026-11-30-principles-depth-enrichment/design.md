# Design

## Context

See proposal.md - Why. The existing guide is a single file `guides/principles.md` with one-to-two sentence entries. The repo already uses depth pages for patterns/architecture (see `patterns/DEPTH-TEMPLATE.md`) and a flat guide layout. The user wants per-principle full sections and per-category files.

## Goals / Non-Goals

**Goals:**
- Restructure into `principles/` with an index plus 11 category files.
- Give each principle a consistent full section: Definition, Rationale, Example, Anti-pattern/Failure mode, Related.
- Keep navigation (SUMMARY.md, README) in sync.

**Non-Goals:**
- Runnable code examples per principle.
- Changing the 110-principle inventory or numbering.
- Altering pattern/architecture pages.

## Decisions

- **Folder + index + category files.** Mirrors how patterns are grouped by category and keeps each file a manageable size. Alternative (one file per principle) rejected: 110 files is excessive and fragments navigation.

- **Section template per principle** (Definition, Rationale, Example, Anti-pattern, Related) to match the depth-page style used elsewhere. Keep entries concise (a few sentences each) to balance depth vs. length.

- **Delete old `guides/principles.md`** after creating the folder, and update SUMMARY/README to the index. Avoid duplicate content.

- **Category file names** use kebab-case of category name, e.g. `solid.md`, `general-design.md`, `architecture.md`, `distributed-systems.md`, `performance.md`, `security.md`, `testing.md`, `api.md`, `development.md`, `functional.md`, `beam-otp.md`.

## Risks / Trade-offs

- [Risk] Large content volume (110 full sections) → Mitigation: tasks grouped by category; verify counts per file.
- [Risk] Broken nav links after restructure → Mitigation: update SUMMARY/README in same change and run mdbook build.
- [Risk] Originality → Mitigation: write explanations from scratch; no pasted text.

## Migration Plan

1. Create `principles/` with index and 11 category files, each principle a full section.
2. Update `docs/SUMMARY.md` to list index + category files under Guides.
3. Update `README.md` guide list to point to index.
4. Remove old `guides/principles.md`.
5. Run `mdbook build` and verify.