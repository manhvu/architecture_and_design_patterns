# Proposal

## Why

The repo is a study resource, but it has no browsable web view. GitHub Pages turns the markdown into a searchable, navigable site so learners can read patterns on mobile or share links.

## What Changes

- Add MkDocs + Material configuration (`mkdocs.yml`) covering everything: patterns, architecture, guides, practice, and a landing page linking to examples.
- Add a GitHub Actions workflow that builds and deploys the site on push to `main` (MkDocs/Material), plus a branch-based `/docs` fallback using Jekyll-free static output.
- Add a `docs/` (or `site/`) entry point and navigation structure mirroring the existing README indexes, preserving all internal links.
- Add a `requirements.txt` (or `pyproject`) pinning MkDocs + Material + plugins, and a local `make docs-serve` / `make docs-build` target.
- Document setup in `guides/github-pages.md`.

## Capabilities

### New Capabilities

- `docs-site-config`: MkDocs/Material configuration, nav structure, theming, and search covering all content.
- `docs-deployment`: GitHub Actions workflow plus branch-based fallback for publishing to GitHub Pages.
- `docs-local-preview`: Local build/serve commands and dependency manifest so contributors can preview the site.

### Modified Capabilities

None — `openspec/specs/` is empty.

## Impact

- New files: `mkdocs.yml`, `requirements.txt`, `.github/workflows/pages.yml`, `docs/index.md` (or nav home), `guides/github-pages.md`, Makefile targets.
- No changes to existing content; links must resolve under the site's base URL.
- Requires Python 3 + pip for local preview; CI uses `actions/setup-python`.
