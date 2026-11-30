# content-organization Specification

## Purpose

Defines the single-source content layout and unified three-pillar navigation that removes duplicate entry points and overlapping guides.

## Requirements

### Requirement: Single source of truth for content
The system SHALL keep `content/` as the sole authoring location for patterns, architecture, practice, and principles, with any root or `docs/` mirrors expressed as explicit symlinks or a documented mapping rather than duplicate trees.

#### Scenario: Maintainer lists content roots
- **WHEN** a maintainer lists the repo root and `docs/`
- **THEN** every patterns, architecture, practice, and principles path resolves to `content/` via a declared symlink or mapping file, and no duplicate markdown tree exists

#### Scenario: New page has one home
- **WHEN** a contributor adds a new pattern, architecture, or principle page
- **THEN** they create exactly one file under `content/` and the navigation picks it up without copying it elsewhere

### Requirement: Unified three-pillar landing
The repo SHALL provide one root landing that routes to design patterns, architecture (application/system), and principles, plus practice and guides, with `README.md` and `index.md` carrying the same structure and links.

#### Scenario: Learner entry from root
- **WHEN** a new learner opens the root landing
- **THEN** they find the three pillars, practice capstones, selection/decision guides, and a suggested study order in one consistent layout

#### Scenario: Landing consistency check
- **WHEN** a maintainer diffs `README.md` against `index.md` navigation sections
- **THEN** headings, pillar order, and link targets match, differing only in GitHub-vs-site chrome

### Requirement: Deduplicated guides and redirect mapping
The system SHALL replace overlapping indexes with one canonical page per scope and SHALL ship a redirect or mapping table for every moved or removed path.

#### Scenario: Overlapping guide cleanup
- **WHEN** a reader follows the pattern selection guide or architecture decision guide
- **THEN** there is exactly one canonical comparison/decision page per pillar covering all items in that pillar, with no competing duplicate

#### Scenario: Moved path still resolves
- **WHEN** a reader opens a pre-move URL or symlink path
- **THEN** they reach the canonical page or a mapping entry that names its replacement, and link checks report zero 404s

### Requirement: SUMMARY mirrors unified index
The mdBook `docs/SUMMARY.md` SHALL list every canonical page exactly once under headings that match the unified landing.

#### Scenario: Nav completeness after reorganization
- **WHEN** a maintainer compares `docs/SUMMARY.md` against the `content/` file list and root landing
- **THEN** every page appears once, headings match the three pillars plus practice and guides, and no orphan page exists
