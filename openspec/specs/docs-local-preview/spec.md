# docs-local-preview Specification

## Purpose

Lets contributors preview the site locally with pinned dependencies and simple commands.

## Requirements

### Requirement: Pinned dependency manifest
A `requirements.txt` (or equivalent) SHALL pin MkDocs, Material, and plugins to known-good versions.

#### Scenario: Reproducible install
- **WHEN** a contributor runs `pip install -r requirements.txt`
- **THEN** the documented build succeeds

### Requirement: Local build and serve targets
The Makefile SHALL provide `docs-build` and `docs-serve` targets.

#### Scenario: Local preview
- **WHEN** a contributor runs `make docs-serve`
- **THEN** the site is served locally and reflects repo content
