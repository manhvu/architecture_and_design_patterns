# Design

## Context

See proposal.md - Why. Existing standard pages already contain intent, motivation,
structure, consequences, usage guidance, examples, a short anti-pattern note, and
links to companion depth pages. Depth pages contain basic recap, complex scenario
with edge cases and pseudocode, and expanded failure-mode guidance. The repo
uses `content/` as the single source of truth, with `docs/SUMMARY.md`,
`README.md`, `index.md`, and `architecture/README.md` as navigation surfaces.

## Goals / Non-Goals

**Goals:**
- Make every standard pattern and architecture page self-contained, including its
  former depth content.
- Preserve all prior depth content and links to runnable examples.
- Remove depth-only files and navigation after verification.
- Keep navigation, templates, and mapping documentation consistent.

**Non-Goals:**
- No changes to runnable examples, capstones, or principles.
- No new patterns or architecture pages.
- No change to mdBook configuration beyond navigation entries.

## Decisions

- **Merge by section, not by appending a generic "Depth" block.**
  Rationale: standard pages already have a defined order; adding a labelled
  "Depth" section would preserve a two-tier reading experience. Instead, move
  the depth page's `Complex Scenario` into a new `## Complex Scenario` section
  and expand the existing `## Anti-Pattern / Failure Mode` (patterns) or
  `## Failure Modes / Trade-offs` (architecture) section with the depth
  content. `Basic Recap` is folded into the existing `Intent` section as one or
  two clarifying sentences when it adds non-redundant information; otherwise it
  is dropped as redundant.
  Alternative considered: append all depth sections verbatim under a new
  `## Depth` heading. Rejected because it keeps the split mental model and
  duplicates intent.

- **Section placement.**
  Pattern pages: `Complex Scenario` is inserted after `## Consequences` and before
  `## When to Use / When Not to Use`; the expanded anti-pattern section remains
  after `## Examples`. Architecture pages: `Complex Scenario` is inserted after
  `## Structure` (or after the illustrative snippet where present) and before
  `## Trade-offs`; failure-mode and constraint content is merged into the
  existing `## Trade-offs` and `## When to Use / When Not to Use` sections, with
  a dedicated `## Failure Modes / Trade-offs` subsection where the depth page had
  one.
  Rationale: keeps the basic-to-advanced reading flow and avoids breaking the
  shared template's required order.

- **Remove depth artifacts only after a link check.**
  Delete `patterns/*/depth/`, `architecture/*/depth/`, `DEPTH-TEMPLATE.md`,
  depth entries in `docs/SUMMARY.md`, depth links in standard pages, and depth
  references in README/index/architecture README/MAPPING after all merges are
  complete and a link check reports zero 404s. Keep a mapping note in
  `content/MAPPING.md` recording the removal and replacement.
  Alternative considered: keep empty depth directories as redirects. Rejected
  because the project's redirect policy allows removing paths once link checks
  are green, and empty directories would leave orphan navigation.

- **Update templates in the same change.**
  `patterns/TEMPLATE.md` and `architecture/TEMPLATE.md` stop referencing depth
  files and instead require the merged sections. `patterns/DEPTH-TEMPLATE.md` is
  removed. This keeps future authoring aligned with the new single-page shape.

- **Specs describe the merged outcome.**
  `pattern-depth-enrichment` and `architecture-depth-enrichment` requirements
  now require depth layers on standard pages and no companion depth pages.
  `explanation-standard` requires the complex scenario section for pattern and
  architecture pages.

## Risks / Trade-offs

- [Risk] Manual merge of 36 pages may drop content or break diagrams.
  → Mitigation: use a consistent merge checklist per page, preserve all
  Mermaid blocks and pseudocode sketches verbatim, and run a before/after
  section and link check.
- [Risk] Long standard pages may hurt readability.
  → Mitigation: keep depth content in clearly labelled sections and retain the
  original short anti-pattern summary before the expanded failure-mode details.
- [Risk] Stale depth links in category READMEs or guides.
  → Mitigation: grep for `depth/` across the repo and remove every reference
  before deleting directories.
- [Risk] mdBook SUMMARY must list each canonical page once.
  → Mitigation: remove all `### ... Depth` subsections and verify SUMMARY
  against the file list.

## Migration Plan

1. Update templates and MAPPING documentation.
2. Merge depth content into all 23 pattern pages.
3. Merge depth content into all 13 architecture pages.
4. Remove depth links from standard pages, category READMEs, architecture
   README, root README, and index.
5. Remove depth entries from `docs/SUMMARY.md`.
6. Delete depth directories and `DEPTH-TEMPLATE.md`.
7. Run link and navigation checks; record the removal in `content/MAPPING.md`.

Rollback: restore the deleted depth directories and references from version
control; standard pages retain their original sections, so rollback only needs
reverting the merged sections.

## Open Questions

None.
