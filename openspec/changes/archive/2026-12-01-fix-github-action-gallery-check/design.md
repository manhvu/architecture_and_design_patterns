# Design

## Context

The gallery generator (`scripts/generate_gallery.py`) shells out to `elixir`, `dart`, `go`, and `cargo` for each example directory. The workflow in `.github/workflows/pages.yml` installs only the Rust toolchain, so any non-Rust example aborts the run before `mdbook build`. Local development works because all four toolchains are installed.

## Goals / Non-Goals

**Goals:**
- Make the CI build job able to run `make gallery-check` end to end.
- Keep toolchain versions reasonably aligned with local development.

**Non-Goals:**
- Changing example code or the generator.
- Pinning exact patch versions beyond what setup actions provide.

## Decisions

- Use official setup actions for each language:
  - `erlef/setup-beam@v1` for Erlang/OTP + Elixir.
  - `dart-lang/setup-dart@v1` for Dart.
  - `actions/setup-go@v5` for Go.
  - Keep `dtolnay/rust-toolchain@stable` for Rust.
- Install toolchains before `make gallery-check` and before `mdbook build` is unaffected.
- Use stable/latest channels rather than exact local versions to reduce maintenance; the generator does not require version-specific features.

## Risks / Trade-offs

- [Toolchain install time increases build duration] → Acceptable; gallery-check requires all runtimes.
- [Version drift between local and CI] → Mitigated by using stable channels; examples are simple and version-agnostic.

## Migration Plan

Update `.github/workflows/pages.yml` only. No rollback needed beyond reverting the commit.