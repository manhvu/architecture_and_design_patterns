# Design

## Context

See proposal.md Why. Greenfield repo: only `openspec/` exists. Target is static markdown + runnable code, no app server or database. Readers are learners; maintainers verify with Elixir, Dart, Go, Rust toolchains. Constraint from user: review refactoring.guru and GeeksforGeeks for coverage only — all prose, diagrams, and code MUST be original.

## Goals / Non-Goals

**Goals:**
- Uniform learnable structure across all 23 patterns with parity in 4 languages.
- Minimal runnable examples a learner can run with one command per language.
- Idiomatic adaptations where a GoF OOP pattern maps awkwardly to a functional language.

**Non-Goals:**
- Full sample applications or frameworks per pattern — examples stay single-scenario and small.
- Video, interactive web runner, or hosted site in v1 — markdown + CLI runs only.
- Performance benchmarking between languages — parity is behavioral, not metric.

## Decisions

- **Layout: `patterns/<category>/<pattern>.md` + `examples/<lang>/<pattern>/` + `guides/` + root `README.md`.**
  Rationale: separates study prose from runnable code; kebab-case names make cross-links predictable. Alternative (one folder per pattern holding all languages) was rejected — it mixes concerns and duplicates guides.
- **Page template: Intent → Motivation scenario → Structure (Mermaid) → Consequences → When/When-not → Examples links → Exercise/self-check.**
  Rationale: mirrors Essential Elements (name/problem/solution/consequences) learners expect, in fixed order for comparability. Alternative free-form pages rejected — incomparable across 23 patterns.
- **Diagrams as Mermaid with ASCII fallback.**
  Rationale: text-native, diffable, no binary assets to copy; renders on GitHub. Alternative (hand-drawn PNGs) rejected — harder to review for originality and version.
- **One scenario per pattern shared across 4 languages (e.g., Strategy: notification routing; Observer: order-status broadcast).**
  Rationale: same observable outcome makes cross-language comparison the lesson. Alternative (different scenario per language) rejected — quadruples authoring and hides parity.
- **Idiomatic mapping over literal port, with an adaptation note where needed.**
  Rationale: Elixir (processes/GenServer, behaviours), Rust (traits, ownership), Go (interfaces, embedding), Dart (classes/mixins) express patterns differently; e.g., Singleton in Elixir is documented as application-env/GenServer registration with a warning, not a Java-style static instance. Alternative (identical class shapes everywhere) rejected — would teach unidiomatic code. Specs require role-mapping comments so the mapping stays explicit.
- **Verification: `mix run` / `dart run` / `go run ./...` / `cargo run` per example plus link-check pass.**
  Rationale: uses each ecosystem's default runner, no extra harness to learn.

## Risks / Trade-offs

- [Risk] 23 patterns × 4 languages = 92 examples drifts or rots → Mitigation: tiny examples, one scenario each, tasks require run-check per example before done.
- [Risk] Accidental paraphrase too close to reference sites → Mitigation: write from structure/outcome first, keep references as a single inspiration list, review diff for verbatim overlap; contribution rule blocks pasting.
- [Risk] Functional-language patterns feel forced (e.g., Prototype, Flyweight in Elixir) → Mitigation: explicit adaptation note + prefer BEAM-idiomatic form (e.g., persistent data + `:erlang` copy semantics, process registry) over literal OOP transliteration.
- [Risk] Scope too large for one change → Mitigation: tasks phase the work (scaffold + 5 pilot patterns fully done first, then batched rollouts with checklists).

## Migration Plan

Greenfield — no migration. Rollout: scaffold layout and template → pilot with 2 patterns end-to-end (one creational, one behavioral) to lock conventions → expand to all 23 → final link + run verification. Rollback is delete-or-revert new directories; no data to migrate.

## Open Questions

- None blocking. Deferrable: whether to add a `docs/` static-site wrapper later; whether to add per-language test asserts vs print-output checks (tasks default to print + expected-output snippet).
