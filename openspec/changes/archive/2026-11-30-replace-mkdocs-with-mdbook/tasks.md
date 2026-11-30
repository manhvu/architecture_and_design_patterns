# Tasks

## 1. mdBook configuration

- [x] 1.1 Create `book.toml` with title, `src = "docs"`, `build-dir = "site"`, and the `mdbook-mermaid` preprocessor, then verify `mdbook build` succeeds.
- [x] 1.2 Create `docs/SUMMARY.md` listing every pattern, architecture, guide, and practice page once, then verify each linked file exists.
- [x] 1.3 Remove `mkdocs.yml` and `requirements.txt`, then verify no active (non-archived) repo file references MkDocs build commands.

## 2. GitHub Actions deployment

- [x] 2.1 Update `.github/workflows/pages.yml` to install Rust, `mdbook`, and `mdbook-mermaid`, run `mdbook build`, and upload the `site/` artifact, then verify the workflow YAML parses.
- [x] 2.2 Update the branch-based fallback instructions to copy `site/` output, then verify the documented commands produce a servable folder.

## 3. Local preview

- [x] 3.1 Update Makefile `docs-build` and `docs-serve` targets to use `mdbook`, then verify `make docs-build` succeeds.
- [x] 3.2 Remove or replace the obsolete `docs-deploy` target and verify `make` lists only supported docs targets.

## 4. Documentation

- [x] 4.1 Rewrite `guides/github-pages.md` for mdBook installation, build, serve, deploy, and fallback, then verify all commands run as written.

## 5. Verification

- [x] 5.1 Run `mdbook build` and confirm zero errors and that search index is generated.
- [x] 5.2 Verify `SUMMARY.md` coverage matches the markdown file list under `patterns/`, `architecture/`, `guides/`, and `practice/`.
- [x] 5.3 Search active files for stale MkDocs/Material references and confirm none remain outside `openspec/changes/archive` and `.venv`.

## Workflow follow-up

- Archive the change after implementation and review requirements are satisfied.
- Verify the archived result.