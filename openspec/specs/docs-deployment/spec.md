# docs-deployment Specification

## Purpose

Publishes the site to GitHub Pages automatically on push to main, with a branch-based fallback.

## Requirements

### Requirement: Actions-based deploy
A GitHub Actions workflow SHALL build MkDocs and deploy to GitHub Pages on push to `main`.

#### Scenario: Push triggers deploy
- **WHEN** a commit is pushed to `main`
- **THEN** the workflow builds the site and publishes it to Pages

### Requirement: Branch-based fallback
The repo SHALL support a `/docs` or `gh-pages` branch fallback that serves a pre-built static copy.

#### Scenario: Fallback serves content
- **WHEN** Pages is configured for the fallback source
- **THEN** the site serves the same content as the Actions build

### Requirement: Documented setup
The setup guide SHALL state how to enable Pages (source selection) and required repo settings.

#### Scenario: New maintainer setup
- **WHEN** a new maintainer reads the guide
- **THEN** they can enable Pages without guessing
