# Principles Entry Template (Shared Explanation Shape)

Every principle entry under `principles/<category>.md` MUST be a full section in this order. Keep entries scannable; diagrams are selective and belong at category or closely related entry level only when a lifecycle, trade-off, or dependency is hard to understand from prose alone. See `content/MAPPING.md` for single-source rules.

## N. Name (example: `## 1. Single Responsibility Principle (SRP)`)

> Scope note (one line, only when the name overlaps another entry or pillar): state the scope and link the counterpart—for example distributed-services versus BEAM supervision, or “canonical treatment: [Hexagonal architecture](../architecture/application/hexagonal.md).”

**Definition.** One or two sentences stating the rule and its boundary in original wording.

**Rationale.** Explain the mechanism: which decision or dependency the rule changes, which trade-off it manages, and what concrete failure occurs without it.

**Example.** Give one minimal but traceable scenario with a starting condition, a decision, the applied mechanism, and an observable consequence. Prefer before/after behavior over a one-shot assertion. For example: “Two payment retries reuse one idempotency key; the second returns the stored receipt instead of creating another charge.”

**Anti-pattern / failure mode.** Name one misuse symptom plus one observable review signal; include unsafe boundaries where relevant.

**Related.** Use Markdown links for every named principle or page, including same-category number references. Link neighboring principles plus at least one cross-pillar application where useful. For topics taught canonically in `architecture/` (Hexagonal, Clean, Onion, CQRS, Event Sourcing), keep this entry a summary and link the canonical page instead of re-teaching it.

Category-level visual checklist:
- [ ] The visual answers a specific relationship, lifecycle, or decision question rather than listing links.
- [ ] A caption explains notation and adjacent prose provides the same lesson without Mermaid.
- [ ] Individual principle entries remain concise; no one-diagram-per-principle quota.
