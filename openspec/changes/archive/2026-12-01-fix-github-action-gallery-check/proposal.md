# Proposal

## Why

The `Deploy GitHub Pages` workflow runs `make gallery-check`, which executes every pattern example across Elixir, Dart, Go, and Rust. The runner only installs the Rust toolchain, so the first Elixir example fails with `FileNotFoundError: 'elixir'` and the deploy never reaches `mdbook build`.

## What Changes

- Install Elixir (with a compatible Erlang/OTP), Dart, and Go toolchains in the GitHub Actions build job alongside the existing Rust toolchain.
- Keep the existing Rust/mdBook setup and gallery freshness check unchanged.

## Capabilities

### New Capabilities

- None.

### Modified Capabilities

- None. This is a CI environment fix; no spec-level behavior changes.

## Impact

- Affected file: `.github/workflows/pages.yml`.
- No changes to examples, generator, or specs. `skip_specs: true` is set for this change.