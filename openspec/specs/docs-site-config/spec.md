# docs-site-config Specification

## Purpose

Configures MkDocs with Material so the whole repo (patterns, architecture, guides, practice) becomes a searchable, navigable site.

## Requirements

### Requirement: Full-content navigation
The site config SHALL include every pattern, architecture, guide, and practice page in its nav, mirroring the root README indexes.

#### Scenario: Nav completeness
- **WHEN** a maintainer compares `mkdocs.yml` nav against the repo file list
- **THEN** every markdown page under `patterns/`, `architecture/`, `guides/`, and `practice/` appears once

### Requirement: Material theme with search
The site SHALL use Material for MkDocs with search enabled and a light/dark toggle.

#### Scenario: Site renders
- **WHEN** a contributor runs the documented build command
- **THEN** the site builds without errors and search returns results for pattern names

### Requirement: Relative links resolve
All internal markdown links SHALL resolve under the site base URL without 404s.

#### Scenario: Link check
- **WHEN** a maintainer runs the documented link check
- **THEN** zero broken internal links are reported
