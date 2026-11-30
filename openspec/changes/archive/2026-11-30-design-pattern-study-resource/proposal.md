# Proposal

## Why

Existing catalogs (refactoring.guru, GeeksforGeeks) are useful references but can't be copied and don't match this repo's goals: an original, study-focused resource with consistent structure plus runnable examples in Elixir, Dart, Go, and Rust. A new from-scratch resource solves the need for a coherent place to learn all 23 GoF patterns by concept, comparison, and hands-on code.

## What Changes

- Create a new original study resource covering all 23 GoF patterns (Creational 5, Structural 7, Behavioral 11 — including Iterator and Interpreter coverage as listed in reference catalogs).
- Each pattern gets an original explanation written from scratch: intent in own words, motivation/problem scenario, solution structure, consequences/trade-offs, and when to use / when not to use.
- Each pattern gets runnable interactive examples in Elixir, Dart, Golang, and Rust sharing one small consistent scenario per pattern, plus a short exercise/self-check.
- Add catalog navigation: README index, category overviews (Creational / Structural / Behavioral), pattern comparison tables, and a pattern-selection guide.
- Establish originality guardrails: no copied text/diagrams from reference sites; references listed as inspiration only with attribution; all diagrams (Mermaid/text) and code drawn fresh.
- Initial repo layout for docs + code (`patterns/`, `examples/<lang>/`, `guides/`) with per-language run instructions.

## Capabilities

### New Capabilities

- `pattern-catalog`: Catalog structure and per-pattern study pages — category overviews, uniform page template, original explanations for all 23 patterns, diagrams, consequences and usage guidance.
- `interactive-examples`: Runnable multi-language examples — one consistent scenario per pattern implemented in Elixir, Dart, Go, Rust, with layout conventions, run commands, and parity checks.
- `study-navigation`: Learning experience around the catalog — root index, learning paths, pattern comparison/selection guides, per-pattern exercises and self-checks, originality and contribution rules.

### Modified Capabilities

None — greenfield repo (no existing specs under `openspec/specs/`).

## Impact

- New files only: docs under `patterns/` + `guides/`, code under `examples/elixir|dart|go|rust/`, root `README.md`.
- No existing code, APIs, or dependencies to migrate (repo currently contains only `openspec/`).
- Requires toolchains only for verification: Elixir, Dart, Go, Rust (used to run/typecheck examples during authoring; not a runtime dependency of the docs).
