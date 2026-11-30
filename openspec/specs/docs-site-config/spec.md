# docs-site-config Specification

## Purpose

Configures mdBook so the whole repo (patterns, architecture, guides, practice) becomes a searchable, navigable site.

## Requirements

### Requirement: Full-content navigation
The site config SHALL include every pattern, architecture, guide, and practice page in its navigation, mirroring the root README indexes.

#### Scenario: Nav completeness
- **WHEN** a maintainer compares the mdBook `SUMMARY.md` against the repo file list
- **THEN** every markdown page under `patterns/`, `architecture/`, `guides/`, and `practice/` appears once

### Requirement: mdBook theme with search
The site SHALL use mdBook with its built-in search and a light/dark theme toggle.

#### Scenario: Site renders
- **WHEN** a contributor runs the documented build command
- **THEN** the site builds without errors and search returns results for pattern names

### Requirement: Relative links resolve
All internal markdown links SHALL resolve under the site base URL without 404s.

#### Scenario: Link check
- **WHEN** a maintainer runs the documented link check
- **THEN** zero broken internal links are reported

### Requirement: Mermaid diagrams render
The built site SHALL render Mermaid diagrams: the mdBook output SHALL include the Mermaid runtime and an initializer so that ` ```mermaid ` code fences are displayed as diagrams rather than plain text.

#### Scenario: Build ships mermaid assets
- **WHEN** a contributor runs the documented build command
- **THEN** the output directory contains the Mermaid runtime and initializer scripts referenced by the site

#### Scenario: Diagram renders as diagram
- **WHEN** a visitor opens a page containing a Mermaid diagram
- **THEN** the diagram is rendered visually rather than shown as source text