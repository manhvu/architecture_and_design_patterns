# Tasks

## 1. Enrich Elixir examples

- [x] 1.1 Rewrite `examples/elixir/<pattern>/main.exs` for all 23 patterns to implement the documented complex scenario with at least two edge cases, keeping role-mapping comments and deterministic output, and verify each runs via `elixir main.exs`.
- [x] 1.2 Add an `EXPECTED:` marker comment to each enriched Elixir example capturing its full stdout and verify the marker matches a fresh run.

## 2. Enrich Dart examples

- [x] 2.1 Rewrite `examples/dart/<pattern>/main.dart` for all 23 patterns to implement the documented complex scenario with at least two edge cases, keeping role-mapping comments and deterministic output, and verify each runs via `dart main.dart`.
- [x] 2.2 Add an `EXPECTED:` marker comment to each enriched Dart example capturing its full stdout and verify the marker matches a fresh run.

## 3. Enrich Go examples

- [x] 3.1 Rewrite `examples/go/<pattern>/main.go` for all 23 patterns to implement the documented complex scenario with at least two edge cases, keeping role-mapping comments and deterministic output, and verify each runs via `go run main.go`.
- [x] 3.2 Add an `EXPECTED:` marker comment to each enriched Go example capturing its full stdout and verify the marker matches a fresh run.

## 4. Enrich Rust examples

- [x] 4.1 Rewrite `examples/rust/<pattern>/src/main.rs` for all 23 patterns to implement the documented complex scenario with at least two edge cases, keeping role-mapping comments and deterministic output, and verify each runs via `cargo run --quiet`.
- [x] 4.2 Add an `EXPECTED:` marker comment to each enriched Rust example capturing its full stdout and verify the marker matches a fresh run.

## 5. Update pattern page expected outcomes

- [x] 5.1 Update the "Expected outcome" line under `## Examples` in all 23 pattern pages to match enriched example output and verify links still resolve.

## 6. Build the HTML gallery generator

- [x] 6.1 Create `scripts/generate_gallery.py` that discovers examples, runs each via its documented command, captures stdout, checks the `EXPECTED:` marker, and writes `docs/examples/gallery.md` with source and output fences grouped by pattern/language.
- [x] 6.2 Add `make gallery` and `make gallery-check` targets and verify `make gallery` produces a gallery that `mdbook build` renders without errors.
- [x] 6.3 Document the generator and targets in `guides/github-pages.md` (or `guides/CONTRIBUTING.md`) and verify the documented command runs as written.

## 7. Wire gallery into docs navigation

- [x] 7.1 Add a gallery entry to `docs/SUMMARY.md` and verify it appears in the built site navigation.
- [x] 7.2 Add a gallery link to the root landing (`README.md`/`index.md`) and verify both landings match.
- [x] 7.3 Add a link to the gallery's anchored section from each pattern page's `## Examples` block and verify zero broken links.

## 8. CI freshness and verification

- [x] 8.1 Add a gallery freshness step to `.github/workflows/pages.yml` (or a separate workflow) and verify it fails on intentional drift.
- [x] 8.2 Run `run.sh all` plus `make gallery-check` and `mdbook build` and verify all pass.

## Workflow follow-up

- Archive the change after review requirements are satisfied.
- Verify the archived result.