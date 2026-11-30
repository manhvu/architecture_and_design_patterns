# Tasks

## 1. Scaffold config and dependencies

- [x] 1.1 Create `mkdocs.yml` with Material theme, search, mermaid superfences, `docs_dir: .`, nav mirroring README indexes, and verify `mkdocs build` succeeds once MkDocs is installed.
- [x] 1.2 Create `requirements.txt` pinning MkDocs + Material (and any plugins) and verify `pip install -r requirements.txt` succeeds in a venv.

## 2. Site entry point and navigation

- [x] 2.1 Add root `index.md` landing page (site home) mirroring README with links to all tracks and verify it renders as the home page.
- [x] 2.2 Complete `mkdocs.yml` nav covering patterns, architecture, guides, practice, and examples overview and verify every nav entry resolves to an existing file.

## 3. Deployment and local preview

- [x] 3.1 Add `.github/workflows/pages.yml` building and deploying on push to main and verify YAML is valid.
- [x] 3.2 Add `make docs-build` and `make docs-serve` targets and verify they invoke the documented commands.
- [x] 3.3 Add branch-based fallback instructions (copy `site/` to `docs/` or gh-pages) in `guides/github-pages.md` and verify the guide is linked from README.

## 4. Verification

- [x] 4.1 Install MkDocs locally (if available), run `mkdocs build --strict`, and verify zero warnings/errors.
- [x] 4.2 Run full internal link check under the site base and verify zero broken links.
- [x] 4.3 Run `openspec validate "github-pages-support" --json` and verify the change passes.
