# Tasks

## 1. CI toolchain setup

- [x] 1.1 Add Elixir/Erlang setup step to `.github/workflows/pages.yml` and verify the workflow YAML is valid
- [x] 1.2 Add Dart setup step and verify it precedes `make gallery-check`
- [x] 1.3 Add Go setup step and verify it precedes `make gallery-check`
- [x] 1.4 Keep Rust setup step and verify `mdbook` install still works

## 2. Verification

- [x] 2.1 Run `make gallery-check` locally (all toolchains present) and verify it exits 0
- [x] 2.2 Inspect the workflow diff and verify every example language has a corresponding setup step