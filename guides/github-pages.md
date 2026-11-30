# GitHub Pages Setup

This repo ships as a MkDocs (Material) site.

## Local preview

```sh
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
make docs-serve        # http://127.0.0.1:8000
make docs-build        # writes ./site
```

## Enable Pages (Actions source — recommended)

1. Repo → Settings → Pages.
2. Source: **GitHub Actions**.
3. Push to `main`; the `Deploy GitHub Pages` workflow builds and publishes.

## Branch-based fallback

If you prefer a branch source instead of Actions:

```sh
make docs-build
# copy the built site to a docs/ folder on main, or push site/ to gh-pages
cp -r site docs
git add docs && git commit -m "docs: publish site" && git push
```

Then set Pages source to **Deploy from a branch** → `main` → `/docs`.

Alternatively use `make docs-deploy` which runs `mkdocs gh-deploy --force` and pushes to the `gh-pages` branch.

## Notes

- `docs_dir: .` means the site root is the repo root; `openspec/`, `examples/`, and build dirs are excluded.
- Mermaid diagrams render via `pymdownx.superfences`.
- Internal links are relative and must stay within the repo.
