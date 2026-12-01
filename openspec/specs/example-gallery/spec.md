# example-gallery Specification

## Purpose

Generates and publishes a browsable HTML gallery of every pattern example, showing its source code and captured run output, and links that gallery from the docs site navigation.

## Requirements

### Requirement: Gallery contains all examples
The generator SHALL produce one gallery page containing every pattern example (23 patterns × 4 languages) with its source code and captured run output, grouped by pattern and language.

#### Scenario: Complete coverage
- **WHEN** a maintainer opens the generated gallery
- **THEN** all 23 patterns appear, each with Elixir, Dart, Go, and Rust subsections containing source and output

#### Scenario: Missing example is visible
- **WHEN** a pattern lacks an example in a language
- **THEN** the gallery marks that subsection as TODO instead of omitting it

### Requirement: Reproducible generation command
The repo SHALL provide a documented command that regenerates the gallery from the current examples, and the generated page SHALL live under the mdBook source tree.

#### Scenario: Regenerate
- **WHEN** a contributor runs the documented command
- **THEN** the gallery page is regenerated and `mdbook build` succeeds

### Requirement: Gallery is linked from docs
The gallery SHALL be reachable from the root landing page, `docs/SUMMARY.md`, and each pattern page's Examples section.

#### Scenario: Navigation resolves
- **WHEN** a reader follows any documented link to the gallery
- **THEN** the gallery page loads without a 404

### Requirement: Gallery freshness check
The repo SHALL provide a check that fails when the committed gallery differs from a fresh generation.

#### Scenario: Drift detection
- **WHEN** examples change without regenerating the gallery
- **THEN** the freshness check reports the drift and exits non-zero