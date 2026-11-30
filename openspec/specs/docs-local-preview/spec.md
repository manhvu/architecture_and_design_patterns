# docs-local-preview Specification

## Purpose

Lets contributors preview the site locally with pinned dependencies and simple commands.

## Requirements

### Requirement: Pinned dependency manifest
A toolchain manifest (or equivalent) SHALL pin the mdBook version (and Rust toolchain if applicable) to known-good versions.

#### Scenario: Reproducible install
- **WHEN** a contributor follows the documented install steps
- **THEN** the documented build succeeds

### Requirement: Local build and serve targets
The Makefile SHALL provide `docs-build` and `docs-serve` targets for mdBook.

#### Scenario: Local preview
- **WHEN** a contributor runs `make docs-serve`
- **THEN** the site is served locally and reflects repo content