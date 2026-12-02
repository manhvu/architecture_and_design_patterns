# Proposal

## Why

The catalog has broad coverage and valid page structure, but too many explanations state definitions and conclusions without showing the reasoning that connects them. Many Mermaid diagrams are shallow node-and-arrow lists: they render successfully yet do not make participant roles, runtime interactions, decision points, or failure paths easier to understand. A dedicated learning-focused pass is needed now so the entire repository teaches concepts effectively rather than merely cataloging them.

## What Changes

- Review every published study page under `content/patterns/`, `content/architecture/`, `content/principles/`, and `content/practice/`, plus the reader-facing guides and landing pages, for explanation gaps, abrupt transitions, unsupported recommendations, and unclear examples.
- Rewrite thin or opaque passages with a consistent learning progression: the problem and constraints first, the concept and participant responsibilities next, then a concrete walkthrough, trade-offs, misuse signals, and an actionable selection or self-check prompt.
- Expand simple Mermaid diagrams into labeled instructional visuals. Pattern pages will explain both static responsibilities and runtime collaboration where useful; architecture pages will show topology plus request, event, scaling, or failure flow; practice pages will show end-to-end workflows; principle category pages and guides will use diagrams only where they clarify relationships or decisions.
- Add concise diagram narratives and captions so readers can interpret each visual without guessing what arrows, boundaries, colors, or branches mean. Preserve text equivalents for accessibility and readers who cannot render Mermaid.
- Update the shared templates and contributing guidance so future pages meet the same explanation and diagram bar instead of repeating the current minimal pattern.
- Validate all edited Markdown, internal links, Mermaid blocks, mdBook output, and existing runnable examples; preserve the current catalog coverage, canonical paths, and original-content rules.

## Capabilities

### New Capabilities

- `instructional-diagrams`: Requirements for Mermaid visuals that explain structure, behavior, decisions, and failure behavior; align with surrounding prose; remain accessible as text; and render consistently across the published study content.

### Modified Capabilities

- `explanation-standard`: Raise the shared explanation bar from section completeness to clear, progressive reasoning with concrete walkthroughs, explicit cause-and-effect, actionable decision guidance, and appropriate support for practice pages and reader guides.

## Impact

- Primarily Markdown and Mermaid changes under `content/` and `guides/`, with corresponding updates to `README.md`, `index.md`, pillar templates, and `guides/CONTRIBUTING.md` where needed.
- Symlinked root and `docs/` views must remain intact; `docs/SUMMARY.md` and `content/MAPPING.md` change only if navigation accuracy requires it.
- No new patterns, architecture styles, principles, capstones, programming languages, or site features. No intentional changes to runnable example behavior or public APIs.
- Existing Mermaid/mdBook tooling will be reused where possible. Any validation helper changes will be limited to checking documentation quality and rendering.
