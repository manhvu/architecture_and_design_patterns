# Proposal

## Why

The documentation site currently builds with MkDocs + Material, but the project wants mdBook as the generator for the git-deployed (GitHub Pages) site. Migrating aligns the docs toolchain with the Rust-based mdBook ecosystem and removes the Python/MkDocs dependency from the deploy path.

## What Changes

- Replace `mkdocs.yml` (Material theme, nav, mermaid superfences) with an mdBook configuration (`book.toml`) plus a `SUMMARY.md` navigation tree covering the same content.
- Replace the GitHub Actions deploy workflow so it installs mdBook, builds the book, and publishes the generated output to GitHub Pages.
- Replace the MkDocs-based local preview (`requirements.txt`, `make docs-build`/`docs-serve`/`docs-deploy`) with mdBook equivalents.
- Update the branch-based fallback and `guides/github-pages.md` to describe mdBook build output.
- Update the `docs/` entry point layout as needed for mdBook's source directory model.
- Update the three docs capabilities (`docs-site-config`, `docs-deployment`, `docs-local-preview`) to require mdBook instead of MkDocs/Material.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `docs-site-config`: site configuration and navigation must be provided by mdBook instead of MkDocs/Material.
- `docs-deployment`: GitHub Actions workflow must build with mdBook instead of MkDocs.
- `docs-local-preview`: local preview must use mdBook instead of MkDocs/pip.

## Impact

- Removed: `mkdocs.yml`, `requirements.txt`, MkDocs-specific workflow steps.
- Added: `book.toml`, `SUMMARY.md` navigation, mdBook build output directory.
- Modified: `.github/workflows/pages.yml`, `Makefile`, `guides/github-pages.md`, `docs/` layout.
- Dependencies: Rust toolchain or prebuilt mdBook binary in CI and for contributors; no Python dependency for docs.
- Behavior: same content scope and search; theme changes from Material to mdBook default.