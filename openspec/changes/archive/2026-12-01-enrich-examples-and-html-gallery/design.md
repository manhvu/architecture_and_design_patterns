# Design

## Context

See `proposal.md` for motivation. Current examples are single-file scripts under `examples/<lang>/<pattern>/` (one entry file per language) with role-mapping comments and a one-line happy-path output. Pattern pages already contain a Complex Scenario section with pseudocode and edge cases. mdBook (src = `docs/`) renders markdown to HTML; `docs/examples` is a symlink to `../examples`.

## Goals / Non-Goals

**Goals:**
- Enrich all 92 examples to implement each pattern's documented complex scenario with at least two edge cases, preserving single-file runnability and role-mapping comments.
- Add a generator that captures each example's stdout and emits a browsable gallery page under `docs/examples/` so mdBook renders it to HTML.
- Wire the gallery into navigation (root landing, `SUMMARY.md`, pattern Examples sections) and into build/CI.

**Non-Goals:**
- No new patterns, languages, or site frameworks.
- No change to pattern prose structure beyond updating "Expected outcome" lines.
- No per-example test harness beyond the existing run verification.

## Decisions

### D1: Enrichment stays single-file and deterministic
Each enriched example remains one entry file per language with deterministic stdout. Edge cases are exercised via sequential calls (concurrent/timeout paths are simulated deterministically) so output is stable for capture and comparison. Alternative: multi-file examples with shared helpers — rejected because it breaks the predictable `examples/<lang>/<pattern>/` layout and run commands.

### D2: Gallery generated as markdown, rendered by mdBook
The generator emits `docs/examples/gallery.md` (a markdown page with fenced code blocks and output blocks). mdBook renders it to HTML, reusing existing syntax highlighting and theme. Alternative: standalone HTML with highlight.js — rejected because it duplicates styling and navigation, and diverges from single-source mdBook output.

### D3: Generator captures actual stdout
The generator runs each example using its documented command, captures stdout, and embeds it. It also checks an optional `EXPECTED:` marker comment in the example file and fails on mismatch. Alternative: manually maintain expected output — rejected because drift is the failure mode this change targets.

### D4: Script in Python, invoked via Makefile
Python 3 is available in the documented toolchains and needs no new dependencies. A `make gallery` target regenerates; `make gallery-check` fails on drift. Alternative: shell-only — rejected because capturing and escaping multi-language output reliably is error-prone.

### D5: Gallery navigation as a single page
One gallery page (not per-pattern pages) keeps SUMMARY.md additions minimal and matches the "one canonical page per scope" rule from content-organization. Patterns link to anchored sections.

## Risks / Trade-offs

- [Large surface (92 files)] → Phase verification by language using `run.sh all`; keep diffs mechanical.
- [Enriched output grows] → Update "Expected outcome" lines on pattern pages in the same change.
- [Generator runtime cost] → Run only in CI and on demand; not in `docs-build` default to keep local preview fast; add optional target.
- [Determinism across platforms] → Avoid locale/time-dependent output; use fixed seeds and explicit ordering.

## Migration Plan

1. Enrich examples language by language (Elixir → Dart → Go → Rust), verifying each with `run.sh`.
2. Update pattern page "Expected outcome" lines.
3. Add generator script and Makefile targets; generate initial gallery.
4. Add `docs/examples/gallery.md` entry to `SUMMARY.md`; link from root landing and pattern Examples sections.
5. Add CI step for gallery freshness.

## Open Questions

None blocking; generator output format details (fence language tags) can be finalized during implementation without changing specs.