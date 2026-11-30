# Tasks

## 1. Create the principles guide

- [x] 1.1 Create `guides/principles.md` with a title, intro, and table of contents linking the 11 categories, and verify the file exists
- [x] 1.2 Add all 110 principles as numbered entries grouped under the 11 category headings in the agreed order, and verify the entry count is 110
- [x] 1.3 Write a concise original one-to-two sentence explanation for each entry, and verify no entry is empty or verbatim copied

## 2. Wire into site and repo navigation

- [x] 2.1 Add a `Principles` entry under Guides in `docs/SUMMARY.md`, and verify the link path resolves to `guides/principles.md`
- [x] 2.2 Add a Principles link to the guides list in `README.md`, and verify the link resolves

## 3. Verify and build

- [x] 3.1 Run `mdbook build` from the repo root and verify it completes with no errors or warnings
- [x] 3.2 Spot-check the built `site/guides/principles.html` renders all 11 category headings and 110 numbered entries, and verify no broken internal links