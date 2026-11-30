# Design

## Context

See proposal.md Why. Repo already holds a design-pattern study resource under `patterns/`, `examples/`, `guides/`. This change adds a separate `architecture/` tutorial; no changes to existing areas. User decisions: mixed tutorial, diagrams + pseudocode only, new top-level area.

## Goals / Non-Goals

**Goals:**
- Keep application vs system tracks visually and structurally separate.
- Make each page scannable with the same order and text-native diagrams.

**Non-Goals:**
- Runnable services, brokers, or cloud deploys — snippets illustrate, they do not run.
- Framework endorsements — no Spring/Kafka vendor lock-in in v1.

## Decisions

- **Layout: `architecture/application/<pattern>.md` + `architecture/system/<pattern>.md` + `architecture/README.md`.**
  Rationale: mirrors the user's two-category mental model and keeps links predictable. Alternative (single flat folder) rejected — mixes code-structure with infrastructure.
- **Page order: Intent → When it helps → Structure (Mermaid) → Rules → Illustrative snippet → Trade-offs → Related patterns.**
  Rationale: same scan order across 13 pages; rules and trade-offs stay explicit for architects. Alternative free-form rejected — incomparable pages.
- **Diagrams as Mermaid, snippets as fenced pseudocode/config sketches.**
  Rationale: text-native, diffable, no image assets; pseudocode avoids implying a runnable stack. Alternative (per-language runnable examples like `patterns/`) rejected per user choice.
- **Decision guide as situation → candidates plus close-pair tables (Hexagonal/Onion/Clean, Layered/Vertical Slice, Modular Monolith/Microservices, EDA/CQRS).**
  Rationale: architects choose by constraints, not alphabetically.

## Risks / Trade-offs

- [Risk] 13 pages drift in tone → Mitigation: one template, one authoring pass per track, link + structure check in tasks.
- [Risk] Pseudocode mistaken for runnable code → Mitigation: label every snippet as illustrative and keep it dependency-free.

## Migration Plan

Additive only. Add `architecture/`, link from root README. Rollback is deleting the new directory.

## Open Questions

None.
