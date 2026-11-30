# Tasks

## 1. Move content under content/

- [x] 1.1 Create `content/` directory and verify it exists
- [x] 1.2 Move `patterns/`, `architecture/`, `principles/`, `practice/` into `content/`, and verify all four exist under `content/`
- [x] 1.3 Create top-level compatibility symlinks `patterns`, `architecture`, `principles`, `practice` pointing to `content/...`, and verify they resolve
- [x] 1.4 Update `docs/` symlinks to point to `content/...`, and verify mdBook source resolution
- [x] 1.5 Update top-level links in `README.md` to `content/...` paths, and verify they resolve

## 2. Verify

- [x] 2.1 Run `mdbook build` from the repo root and verify it completes with no errors or warnings
- [x] 2.2 Spot-check built pages for patterns, architecture, principles, and practice, and verify no broken internal links