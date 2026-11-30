# Tasks

## 1. Install Mermaid assets

- [x] 1.1 Run `mdbook-mermaid install` in the repo root and verify `book.toml` gains `additional-js = ["mermaid.min.js", "mermaid-init.js"]` plus the two asset files
- [x] 1.2 Run `mdbook build` and verify `site/` contains hashed `mermaid-*.js` files

## 2. Verify rendering

- [x] 2.1 Inspect a built page containing a diagram (e.g. `site/patterns/creational/singleton.html`) and verify it references the mermaid scripts and contains a `pre.mermaid` block
- [x] 2.2 Serve locally (`mdbook serve`) and confirm a diagram renders visually (no source text fallback)

## 3. Documentation

- [x] 3.1 Update `guides/github-pages.md` to note the committed mermaid assets and the `mdbook-mermaid install` regeneration command, and verify the guide's commands run as written

## 4. Integration check

- [x] 4.1 Run `mdbook build` once more from a clean state and confirm zero warnings/errors and that all mermaid assets are present
