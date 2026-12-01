# Design

## Context

See proposal.md Why. Current state: `content/` is the single source of truth (`content/MAPPING.md`), with pillar templates at `content/patterns/TEMPLATE.md`, `content/architecture/TEMPLATE.md`, `content/principles/TEMPLATE.md`, contributing rules in `guides/CONTRIBUTING.md`, and runnable examples under `examples/<lang>/<pattern>/` (92 total). Recent merges added depth sections into standard pages; no unified review pass has run since. Constraint: content-only change, no toolchain or site-config changes except minimal example fixes.

## Goals / Non-Goals

**Goals:**

- One repeatable review loop applied uniformly per pillar, verifiable against `specs/content-quality-review/spec.md`.
- Bring prose, structure, links, and examples into compliance with existing specs without changing those specs.
- Leave an explicit follow-ups list for gaps that need new material.

**Non-Goals:**

- No new patterns, architectures, principles, capstones, languages, or site features.
- No rewrites for style preference alone; minimal diffs that fix demonstrable defects.
- No changes to `openspec/specs/` requirements or to build/deploy config.

## Decisions

**Decision 1: Pillar-phased review with a shared checklist, not one big-bang edit.**

- What: Run review in pillar order — patterns → architecture → principles → practice → guides/examples sweep — using one checklist derived from the new spec (editorial, template, accuracy, examples, links, scope).
- Why: 60+ pages plus 92 examples is too large to verify at once; phases keep diffs reviewable and allow early pillars to set terminology precedents for later ones.
- Alternative considered: Alphabetical file order across pillars — rejected because it scatters terminology decisions and breaks cross-pillar link verification.
- Alternative considered: Split into per-pillar OpenSpec changes — rejected per user request for a single umbrella change; phases inside one change preserve unified acceptance.

**Decision 2: Verify examples by running them, verify prose by checklist plus sampling.**

- What: Every example must pass its toolchain check (`elixir main.exs` / `dart main.dart` / `go run` / `cargo run` or documented equivalent); prose accuracy checked against template plus targeted technical review of trade-offs and failure advice.
- Why: Running all 92 examples is mechanical and objective; full line-edit of every paragraph by hand does not scale, so accuracy review focuses on high-risk guidance (concurrency, retries, consistency, isolation, payments).
- Alternative considered: Read-only example inspection — rejected because drift between prose outcome and actual output is a known failure mode the spec explicitly forbids.

**Decision 3: Record don't build for out-of-scope gaps.**

- What: Missing diagrams, thin edge cases, or requests for new capstones become follow-up entries, not in-review additions.
- Why: Keeps this change bounded and shippable; prevents scope creep from blocking the quality bar.
- Alternative considered: Fix-everything-found — rejected as unbounded for a single change.

**Decision 4: Single new spec as the acceptance contract.**

- What: Add `content-quality-review` as the only spec delta; leave all existing capability specs untouched.
- Why: Existing specs already define required shape; a separate review-acceptance spec avoids churning stable requirements while giving tasks testable completion criteria.
- Alternative considered: MODIFIED deltas on 6+ existing specs — rejected as noise with no behavior change.

## Risks / Trade-offs

- [Risk] Volume overwhelms review → Mitigation: pillar phases with per-phase link/example gates; stop-the-line on terminology decisions before proceeding.
- [Risk] Subjective style edits balloon diffs → Mitigation: only fix demonstrable defects (typos, broken links, missing sections, wrong guidance); style-only changes out of scope.
- [Risk] Example toolchain differences across machines → Mitigation: use documented run commands from `run.sh`/READMEs; record environment-pinned failures as follow-ups rather than rewriting examples to fit one machine.
- [Risk] Contradictory cross-pillar advice missed → Mitigation: explicit canonical-place check per Related link (principle summary vs canonical architecture page; pattern vs practice capstone).
- Trade-off: Minimal diffs preserve history and reviewability but leave some prose less polished than a full rewrite would.

## Migration Plan

Content-only, no deployment migration. Rollout: land pillar phases in order; each phase keeps `content/MAPPING.md` symlink rules and `docs/SUMMARY.md` listing intact. Rollback: revert markdown diffs per pillar; no data or config to restore. Verification per phase: heading-order check, link check, Mermaid render, example run for that pillar's patterns.

## Open Questions

- None that block specs or task breakdown. Tool versions for the example sweep (Elixir/Dart/Go/Rust) will be pinned at implementation time from the local toolchains.
