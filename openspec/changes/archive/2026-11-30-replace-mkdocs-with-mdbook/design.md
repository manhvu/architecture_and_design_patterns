# Design

## Context

See proposal.md - Why. The repo already ships an mdBook-capable toolchain locally (`mdbook 0.5.4`, `mdbook-mermaid 0.17.1`). Current docs are built with MkDocs + Material from `docs/` (symlinked content), `mkdocs.yml`, `requirements.txt`, and `.github/workflows/pages.yml`. `docs/` contains symlinks to top-level content directories plus `index.md`.

## Goals / Non-Goals

**Goals:**
- Preserve the full content scope (patterns, architecture, guides, practice) and built-in search.
- Keep the existing `docs/` symlink strategy so markdown is not duplicated.
- Provide local build/serve commands and an Actions-based GitHub Pages deploy.
- Keep a branch-based fallback serving the same built output.

**Non-Goals:**
- Rewriting or reorganizing markdown content.
- Changing mermaid diagram syntax in source files.
- Supporting multiple simultaneous doc generators.

## Decisions

- **Source directory: keep `docs/` as mdBook `src`.**
  mdBook allows `src = "docs"` in `book.toml`; the existing directory symlinks resolve correctly under that root. `docs/SUMMARY.md` becomes the navigation source.
  Alternative (copy all markdown into `src/`) rejected — drift and double maintenance.

- **Navigation: hand-maintained `docs/SUMMARY.md` mirroring the current nav.**
  mdBook requires `SUMMARY.md`; there is no auto-discovery. A completeness check in tasks compares `SUMMARY.md` entries to the markdown file list.
  Alternative (generate SUMMARY from a script) considered but adds tooling; manual nav matches prior MkDocs approach. A validation step guards drift.

- **Output directory: `build-dir = "site"` in `book.toml`.**
  Reuses the existing `.gitignore` entry and familiar artifact path. Default mdBook output is `book/`, but `site/` avoids new ignore rules and keeps guide examples stable.

- **Mermaid: enable `mdbook-mermaid` preprocessor.**
  Preserves existing mermaid fences. Requires contributors and CI to install `mdbook-mermaid 0.17.1`.
  Alternative (drop mermaid rendering) rejected — would lose diagrams.

- **Dependencies: document `cargo install mdbook --version 0.5.4` and `cargo install mdbook-mermaid --version 0.17.1` (or prebuilt binaries).**
  No `requirements.txt`. Rust toolchain is already used by example builds, so it is not a new ecosystem for the repo.

- **CI install: use `cargo install` with pinned versions.**
  Deterministic and avoids third-party action version drift. Slower than prebuilt actions but acceptable for a docs-only workflow.

- **Branch fallback: copy `site/` output (not `book/`) to the fallback branch/folder.**
  Matches the configured build directory.

## Risks / Trade-offs

- [Risk] mdBook's default theme differs from Material → Mitigation: accept mdBook's built-in light/dark toggle and search; document visual change.
- [Risk] `SUMMARY.md` can drift from the file tree → Mitigation: add a verification step comparing entries to markdown files.
- [Risk] Symlinks in `docs/` must remain intact in CI checkout → Mitigation: `actions/checkout` preserves symlinks on Linux; verify in workflow.
- [Risk] Mermaid preprocessor version mismatch → Mitigation: pin `mdbook-mermaid` version in docs and CI.
- [Risk] Removing Python docs dependency may surprise contributors expecting `pip install` → Mitigation: update `guides/github-pages.md` with Rust-based install steps.

## Migration Plan

1. Add `book.toml` and `docs/SUMMARY.md`; remove `mkdocs.yml` and `requirements.txt`.
2. Update `.github/workflows/pages.yml` to install Rust/mdBook and build to `site/`.
3. Update `Makefile` targets and `guides/github-pages.md`.
4. Update `.gitignore` if output path changes (none needed if `site/`).
5. Rollback: restore MkDocs files from git history and revert workflow.

## Open Questions

None.