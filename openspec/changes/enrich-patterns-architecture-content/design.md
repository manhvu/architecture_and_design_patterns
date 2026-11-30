# Design

## Context

See proposal.md Why. Existing content: `patterns/` (23 GoF pages + runnable 4-language examples) and `architecture/` (13 pages + diagrams + pseudocode). This change adds depth and practice without altering those pages. User decisions: mixed depth, language-agnostic, per-pattern layering plus capstones.

## Goals / Non-Goals

**Goals:**
- One depth page per existing pattern with a fixed three-layer order.
- Capstones that force multi-pattern reasoning under constraints.
- Text-native artifacts (Mermaid + pseudocode), no new runtime matrix.

**Non-Goals:**
- New patterns beyond the existing 23 + 13.
- Runnable services/brokers or new language examples — sketches stay non-runnable.

## Decisions

- **Depth files as `patterns/<category>/depth/<pattern>.md` and `architecture/<track>/depth/<pattern>.md`.**
  Rationale: keeps originals untouched and groups enrichment for review. Alternative (in-page sections) rejected — inflates every original page and mixes beginner + advanced tone.
- **Depth page order: Basic Recap → Complex Scenario (edge cases + pseudocode) → Anti-Pattern / Failure Modes.**
  Rationale: fixed scan order across 36 depth pages; anti-pattern at the end reinforces review signals.
- **Capstones under `practice/` as one file each with brief, constraints, required patterns, rubric.**
  Rationale: objective self-check without execution; easy to grade in review. Alternative (one long practice.md) rejected — hard to navigate and track progress.
- **Navigation via root README + `architecture/README.md` enrichment links and a `practice/README.md` index.**
  Rationale: preserves existing indexes, adds one new practice hub.

## Risks / Trade-offs

- [Risk] 36 depth pages + 6 capstones drift in tone → Mitigation: shared depth template, batched authoring per track, structure + link checks in tasks.
- [Risk] Pseudocode mistaken for runnable → Mitigation: label every sketch illustrative/non-runnable, same as architecture tutorial.

## Migration Plan

Additive only. Rollback is deleting `depth/` folders and `practice/` plus README links.

## Open Questions

None.
