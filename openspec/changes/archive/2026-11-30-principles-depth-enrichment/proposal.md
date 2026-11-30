# Proposal

## Why

The current principles guide gives each principle only a one-to-two sentence summary. Learners asking "explain more" have no deeper treatment (rationale, example, anti-pattern, related principles) and must leave the site. Enriching each principle to a full section makes the guide a self-contained study resource comparable to the pattern and architecture depth pages.

## What Changes

- Reorganize the principles guide from a single `guides/principles.md` into a folder `principles/` with an index page plus one file per category (11 files), each containing full sections for its principles.
- Expand every principle entry from a one-liner into a full section: definition, rationale, example, anti-pattern/failure mode, and related principles.
- Update `docs/SUMMARY.md` and `README.md` to point at the new index and category pages.
- Remove the old `guides/principles.md` once the folder is in place.
- Modify the `engineering-principles` spec to reflect the deeper format and folder layout.

## Capabilities

### New Capabilities
None.

### Modified Capabilities
- `engineering-principles`: principle entries become full sections (definition, rationale, example, anti-pattern, related), and the guide moves from one file to a folder with an index plus per-category files.

## Impact

- New: `principles/README.md` (index), `principles/<category>.md` (11 files)
- Removed: `guides/principles.md`
- `docs/SUMMARY.md`, `README.md` navigation updates
- Spec: `openspec/specs/engineering-principles/spec.md` (MODIFIED requirements)