# Proposal

## Why

Depth content currently lives in separate companion pages under `*/depth/`, forcing
readers to jump between a standard page and its depth page and allowing the two
to drift. Merging those layers into the standard pages gives one complete,
self-contained page per topic and removes the extra navigation and maintenance
surface.

## What Changes

- Fold each depth page's basic recap, complex scenario, edge cases, pseudocode
  sketch, and expanded anti-pattern / failure-mode content into its standard
  pattern or architecture page.
- Remove the separate `patterns/*/depth/` and `architecture/*/depth/` trees,
  `DEPTH-TEMPLATE.md`, depth sections in `docs/SUMMARY.md`, and all
  `depth/...` links after the merge.
- Update `content/patterns/TEMPLATE.md`, `content/architecture/TEMPLATE.md`,
  `content/MAPPING.md`, root `README.md` / `index.md`, and
  `architecture/README.md` so the standard pages are the single home for depth.
- Update the affected specs so depth layers are required on standard pages rather
  than on companion depth pages.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `pattern-depth-enrichment`: Depth layers are required on each standard GoF
  pattern page instead of on a companion depth page.
- `architecture-depth-enrichment`: Depth layers are required on each standard
  architecture page instead of on a companion depth page.
- `explanation-standard`: The shared explanation format includes a complex
  scenario with edge cases and expanded failure-mode guidance on standard pages.

## Impact

- Expands 23 GoF and 13 architecture standard pages.
- Removes 36 depth files plus depth templates and depth navigation entries.
- Updates templates, mapping documentation, and navigation; runnable examples
  and capstones are unchanged.
