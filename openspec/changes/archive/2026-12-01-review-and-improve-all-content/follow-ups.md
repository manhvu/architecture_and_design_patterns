# Review Follow-ups (out-of-scope gaps, not built in this change)

Recorded per `specs/content-quality-review/spec.md` — review stays bounded; larger gaps become follow-ups.

## Done in this change

- `run.sh all` skipped non-directories (`[ -d "$p" ] || continue`) so `examples/*/README.md` no longer reports FAIL; all 92 examples verified OK.
- 16 pattern pages (creational + behavioral) gained the template intro line under `## Examples` to match structural pages and `content/patterns/TEMPLATE.md`.
- Cross-pillar Related links added: abstract-factory → Dependency Inversion, prototype → Composition over Inheritance, composite → Composition over Inheritance.
- American spelling normalized: `cancelled` → `canceled` in composite.md and facade.md.
- `content/principles/TEMPLATE.md` placeholder link `(...)` replaced with concrete Hexagonal example.
- `content/architecture/TEMPLATE.md` now documents allowed extensions (`## Comparison`, `## Failure Modes / Trade-offs`, `### Constraint-based use / avoid`) used consistently by all 13 architecture pages.

## Explicit follow-ups (not built)

- Consider a practice router (§4) in `guides/selection.md` — currently only patterns/architecture/principles have chooser sections, so `content/practice/README.md` has no selection-guide link by design.
- `README.md` vs `index.md` running-examples prose differs by two lines ("Quick ways (from repo root):" / "Or manually:"); page lists are identical — unify only if mdBook home should match verbatim.
- Toolchain pins at review time: Elixir 1.20.5 / OTP 29, Dart 3.14.0, Go 1.27.4, cargo 1.99.0 (macOS arm64). Re-run `run.sh all` on other platforms before archiving if CI covers them.

## Scope discipline

- No new pillars, patterns, principles, capstones, languages, or site features introduced. Diff is corrections, clarifications, and alignment only.
