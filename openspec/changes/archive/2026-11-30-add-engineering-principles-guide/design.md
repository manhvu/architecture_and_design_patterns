# Design

## Context

See proposal.md - Why. The repo is an mdBook site (`src = docs`) with guides under `guides/` and a `docs/SUMMARY.md` navigation file. Guides are flat markdown files (see `guides/selection.md`). Content must be original per `guides/CONTRIBUTING.md`.

## Goals / Non-Goals

**Goals:**
- Produce one navigable principles reference page consistent with existing guide style.
- Keep entries concise (one-to-two sentences) so the page stays scannable.
- Preserve the exact 110-principle inventory and 11-category grouping from the request.

**Non-Goals:**
- Runnable examples or depth pages for principles.
- Rewriting or reorganizing existing pattern/architecture pages.
- Adding new build tooling or navigation mechanisms.

## Decisions

- **Single flat guide file (`guides/principles.md`).** Matches the existing guide layout and mdBook flat-file navigation. Alternative (one file per category under `guides/principles/`) was considered but would fragment the reference and require a new index; rejected for simplicity. Can be split later if the page grows unwieldy.

- **Numbered entries grouped by category, preserving the source numbering (1–110).** Keeps a stable cross-reference handle ("principle 34") and matches the user-provided list. Alternative (re-number per category) rejected because cross-references would become ambiguous.

- **Concise elaboration only.** Each entry gets a one-to-two sentence plain-language explanation plus, where useful, a "see also" link to an existing pattern/architecture page. Long essays are out of scope; depth can be added later.

- **Register in `docs/SUMMARY.md` under Guides and add a one-line link in README.md.** Satisfies the site nav completeness requirement without changing build config.

## Risks / Trade-offs

- [Risk] Page length (~110 entries) may be long for a single mdBook page → Mitigation: use category headings and a top table of contents; split into per-category pages later if needed.
- [Risk] Principle wording may overlap with external sources → Mitigation: write explanations from scratch per CONTRIBUTING rules.
- [Risk] Source list contains 110 items; transcription errors possible → Mitigation: tasks include a verification pass counting entries and categories.

## Migration Plan

1. Create `guides/principles.md` with all 110 entries.
2. Add `Principles` entry to `docs/SUMMARY.md` under Guides.
3. Add link in root README.md guide list.
4. Run `mdbook build` to confirm no warnings and nav renders.
5. Rollback: remove the new file and the two nav edits.