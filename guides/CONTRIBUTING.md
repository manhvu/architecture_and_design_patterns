# Contributing — Originality, Explanation, and Diagram Rules

> Part of the unified study index: [Home](../index.md). Single source of truth is `content/` — see [content/MAPPING.md](../content/MAPPING.md).

All content here is original study material. Reference catalogs are inspiration only.

## Inspiration sources (coverage only)

- refactoring.guru Design Patterns catalog — used to confirm the 23-pattern list and category grouping.
- GeeksforGeeks Catalog of Design Patterns — used to confirm pattern names and the Essential Elements lens (name / problem / solution / consequences).

Do not copy from these or any other source.

## No-paste rule

- MUST write every paragraph, diagram, and code example from scratch.
- MUST NOT paste text, images, or code from refactoring.guru, GeeksforGeeks, Wikipedia, or books.
- Diagrams MUST be authored as Mermaid or ASCII in the page — no downloaded images.
- Code MUST be an original minimal scenario; do not port reference-site implementations line-for-line.

## Where to put it (single source)

- Author exactly one file under `content/` (`patterns/`, `architecture/`, `principles/`, `practice/`). Root and `docs/` paths are symlinked views — do not author duplicates.
- New pages MUST be listed in `docs/SUMMARY.md` under the matching pillar (1 Patterns, 2 Architecture, 3 Principles, 4 Practice, 5 Guides) exactly once.
- Selection guidance is canonical in `guides/selection.md` (§1 patterns, §2 architecture, §3 principles, §4 practice). Category READMEs link to it; do not create competing decision tables.
- Generated files, including `examples/gallery.md` and `site/`, MUST NOT be hand-edited. Change their source or generator and regenerate.

## Shared explanation shape

- Patterns: follow `content/patterns/TEMPLATE.md` — Intent → Motivation → Structure → Consequences → Basic Recap → Complex Scenario → When to Use/Not → Examples → Anti-pattern → Related → Exercise → Self-check.
- Architecture: follow `content/architecture/TEMPLATE.md` — Intent → When It Helps → Structure → Rules → Snippet → Basic Recap → Complex Scenario → Trade-offs → When to Use/Not → Anti-pattern → Related.
- Principles: follow `content/principles/TEMPLATE.md` — Definition → Rationale → Example → Anti-pattern → Related.
- Capstones: connect Brief → Constraints → Required Patterns → workflow/worked outcome → Solution Sketch → Rubric.

Depth content belongs in these standard sections, not parallel “deep dive” pages.

### Reasoning and walkthrough standard

- Start with a concrete problem and constraint, explain the mechanism that changes it, and end with an observable result.
- Give examples starting conditions, actors or inputs, ordered interactions, output, and one meaningful alternative or failure response.
- When introductory and complex scenarios differ, map their corresponding roles explicitly and state the new constraint.
- Make Basic Recap synthesize responsibilities and alternatives; do not repeat Intent verbatim.
- Keep short misuse/review-signal pairs scannable, then use expanded failure guidance for new operational detail rather than repetition.
- Compare plausible alternatives and state when a simpler choice is better.
- Exercises and self-checks MUST require application, comparison, or failure reasoning—not definition recall alone.

### Diagram standard

- Every pattern and architecture page MUST retain a labeled structural lesson and add a behavioral view for a representative collaboration, transition, request, event, or failure.
- Every capstone MUST show its end-to-end workflow and map required patterns to visible responsibilities and rubric evidence.
- Principles, overviews, and guides use diagrams selectively for relationships, lifecycles, or decisions. Do not add link-list diagrams or one per principle.
- Begin each nontrivial diagram with “How to read” or an equivalent learning caption. Use the same participant names in prose, pseudocode, and diagrams.
- Label non-obvious arrows and branches. Explain subgraphs, dashed lines, colors, loops, and failure notation; never rely on color alone.
- Add an adjacent text walkthrough that communicates the same trigger, sequence, decision, outcome, and failure path when Mermaid is unavailable.
- Prefer conservative `flowchart`, `sequenceDiagram`, `stateDiagram-v2`, and simple class-relation syntax. Split structure from behavior when one canvas would be crowded.

## Canonical-place rule (no full duplication)

- Architecture patterns are canonical in `content/architecture/*`. Principle entries that overlap (Hexagonal, Clean, Onion, CQRS, Event Sourcing) MUST be summaries linking the canonical page, not re-teachings.
- Disambiguate near-duplicates by scope in the title and cross-link counterparts (for example Fault Isolation distributed-services versus BEAM supervision).
- Every named related principle or page MUST be a usable Markdown link, not a plain-text name or number.

## Declaration

Every new page or example declares in its PR/commit message:

> Original wording, fresh diagram, no reference-site content pasted.

## Review checklist

- [ ] Single canonical source file; `docs/SUMMARY.md` lists it once under the right pillar and no generated file was hand-edited.
- [ ] Page follows its pillar template order and every required section has a distinct purpose.
- [ ] Problem → mechanism → outcome is clear, with scenario handoffs and a concrete worked example.
- [ ] At least one benefit, cost, use-when, avoid-when, and plausible simpler or neighboring alternative.
- [ ] Structural and behavioral visuals meet the applicable diagram standard; every visual has a caption and text equivalent.
- [ ] Anti-pattern includes an observable review signal; Related entries are working links with no duplicate canonical targets.
- [ ] Exercise/self-check requires reasoning, and capstone rubric criteria map to workflow evidence.
- [ ] Pattern examples in all four languages run and prove the documented behavioral outcome; role-mapping comments remain present.
- [ ] `make docs-check` passes inventory, internal links, mdBook build, and browser-side Mermaid checks.
- [ ] New complex diagrams are inspected in light/dark themes and a narrow viewport for clipping and legibility.
- [ ] `make gallery-check` passes; run `./run.sh all` before changing documented example behavior or completing a broad content review.
