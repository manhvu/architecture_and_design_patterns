# Tasks

## 1. Create index and category files

- [x] 1.1 Create `principles/README.md` index with intro and table of contents linking the 11 category files, and verify the file exists
- [x] 1.2 Create `principles/solid.md` with principles 1-5 as full sections, and verify 5 entries
- [x] 1.3 Create `principles/general-design.md` with principles 6-20 as full sections, and verify 15 entries
- [x] 1.4 Create `principles/architecture.md` with principles 21-33 as full sections, and verify 13 entries
- [x] 1.5 Create `principles/distributed-systems.md` with principles 34-52 as full sections, and verify 19 entries
- [x] 1.6 Create `principles/performance.md` with principles 53-61 as full sections, and verify 9 entries
- [x] 1.7 Create `principles/security.md` with principles 62-69 as full sections, and verify 8 entries
- [x] 1.8 Create `principles/testing.md` with principles 70-77 as full sections, and verify 8 entries
- [x] 1.9 Create `principles/api.md` with principles 78-84 as full sections, and verify 7 entries
- [x] 1.10 Create `principles/development.md` with principles 85-92 as full sections, and verify 8 entries
- [x] 1.11 Create `principles/functional.md` with principles 93-100 as full sections, and verify 8 entries
- [x] 1.12 Create `principles/beam-otp.md` with principles 101-110 as full sections, and verify 10 entries

## 2. Navigation and cleanup

- [x] 2.1 Replace the single Principles entry in `docs/SUMMARY.md` with the index and 11 category files under Guides, and verify all link paths resolve
- [x] 2.2 Update the Principles link in `README.md` to point to the index, and verify it resolves
- [x] 2.3 Remove old `guides/principles.md`, and verify no remaining references to it

## 3. Verify

- [x] 3.1 Run `mdbook build` from the repo root and verify it completes with no errors or warnings
- [x] 3.2 Spot-check rendered pages and verify total principle entries across category files equals 110 with no broken internal links