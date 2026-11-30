# Design

## Context

See proposal.md Why. Repo is pure markdown + small code examples with no build system. GitHub Pages support is additive: config, workflow, and a local preview path. MkDocs/Material chosen per user. Content scope: everything.

## Goals / Non-Goals

**Goals:**
- One command to build/serve locally.
- CI deploy on push to main.
- Branch-based fallback for users who prefer it.

**Non-Goals:**
- Reorganizing content or changing markdown.
- Hosting a backend or search service beyond Material's built-in search.

## Decisions

- **Docs home: keep root `README.md` as landing page via `docs/index.md` shim or MkDocs `docs_dir` pointing at repo root with an `index.md`.**
  Rationale: MkDocs requires a `docs/` directory. Option A: set `docs_dir: .` and use README as home — risky because build artifacts. Option B: create `docs/` with an `index.md` that includes the README via `!!!include` or a symlink. We'll use a small `docs/index.md` that links into the tree and set `docs_dir: docs`, with `nav` referencing `../patterns/...` — MkDocs allows referencing files outside docs_dir via `../`? MkDocs only serves files under docs_dir. Therefore we will instead set `docs_dir: .` and exclude build dirs via `.gitignore` and `exclude_docs`/`watch`. Simpler and avoids duplication. Decision: `docs_dir: .`, exclude `openspec/`, `examples/*/target/`, etc., and treat `README.md` as home by setting `index.md`? MkDocs needs `index.md` at docs root. We'll add a top-level `index.md` (or rename README) — actually keep README.md and add `index.md` that redirects/includes README content. Final: add `index.md` at repo root as the site home, keep README.md for GitHub; both can share a short landing with links.
  Alternative (duplicate all markdown into `docs/`) rejected — drift and double maintenance.
- **Nav generated manually in `mkdocs.yml` grouped by track**, mirroring root README and architecture README.
- **Deployment: GitHub Actions using `mkdocs gh-deploy` (pushes to gh-pages) OR `actions/deploy-pages`. We'll use `mkdocs gh-deploy --force` triggered on push to main, plus document the `/docs` folder fallback where the built `site/` is copied.**
  Rationale: simplest, well-supported. Alternative (Actions deploy-pages) also fine; we'll provide the gh-deploy workflow and note the Pages source setting.
- **Local preview: `make docs-serve` runs `mkdocs serve`; `make docs-build` runs `mkdocs build`.**
- **Dependencies pinned in `requirements.txt`: mkdocs, mkdocs-material, mkdocs-mermaid2-plugin (or pymdownx superfences for mermaid). Material supports mermaid via superfences, so no extra plugin needed.**

## Risks / Trade-offs

- [Risk] Mermaid diagrams need superfences config → Mitigation: enable `pymdownx.superfences` with mermaid custom fence in mkdocs.yml.
- [Risk] `docs_dir: .` pulls in openspec/ and target/ → Mitigation: `exclude_docs` list and .gitignore; also set `site_dir: site` (gitignored).
- [Risk] Links using relative `../` may break under MkDocs → Mitigation: test build in task verification; adjust nav to flat references since docs_dir is root.

## Migration Plan

Additive only. No content changes. Rollback is deleting config/workflow/requirements and the index.md.

## Open Questions

None.
