# Proposal

## Why

Top-level content is spread across several sibling directories (`patterns/`, `architecture/`, `principles/`, `practice/`), making the repo feel flat and inconsistent. Grouping all study content under a single `content/` root gives a clearer taxonomy while preserving existing paths via compatibility symlinks.

## What Changes

- Create `content/` and move `patterns/`, `architecture/`, `principles/`, and `practice/` into it.
- Add top-level compatibility symlinks (`patterns`, `architecture`, `principles`, `practice`) pointing into `content/` so existing references and historical docs keep resolving.
- Update `docs/` symlinks to point at `content/...` so mdBook resolves the new locations.
- Update `README.md` top-level links to the `content/` paths.
- No spec-level behavior changes (site navigation paths remain the same via symlinks); `skip_specs: true`.

## Capabilities

### New Capabilities
None.

### Modified Capabilities
None.

## Impact

- New top-level: `content/`
- Moved: `patterns/`, `architecture/`, `principles/`, `practice/` → `content/`
- New symlinks: top-level `patterns`, `architecture`, `principles`, `practice`, and `docs/patterns`, `docs/architecture`, `docs/principles`, `docs/practice`
- `README.md`, `docs/SUMMARY.md` (unchanged paths via symlinks)