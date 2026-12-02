# Design

## Context

See `proposal.md` — Why. The canonical catalog contains 23 pattern pages, 13 architecture pages, 110 principles across 11 category files, and 6 capstones. `content/` is the single source of truth; root and `docs/` content paths are mapped views, so edits must not be made through those mirrors. Existing templates require particular sections, and the prior content-quality review already established editorial, link, example, and Mermaid-validity checks. This change deliberately authorizes deeper instructional additions that the earlier minimal-review scope deferred.

The reader-facing source inventory has 73 Markdown files, 68 of them listed in `docs/SUMMARY.md`, and 51 Mermaid blocks. All 51 blocks are flowcharts. All 23 pattern diagrams are small static graphs with unlabeled arrows; architecture pages generally have two static topologies rather than two learning perspectives. Principles and capstones have no diagrams. Among the 53 substantive instructional pages, 36 have diagrams and 17 do not.

Current examples show the core problem: `content/patterns/behavioral/strategy.md` has a small static flowchart but no runtime collaboration view, while `content/architecture/system/event-driven.md` has topology diagrams whose operational walkthrough remains mostly in prose. Pattern lessons often switch between introductory and complex scenarios without mapping their roles, and repeated recap/misuse blocks sometimes restate rather than deepen earlier material. Principle entries are consistently brief, with many plain-text rather than clickable related references, and capstones have strong briefs and rubrics but no workflow visual. The site uses mdBook with `mdbook-mermaid` 0.17.1 in CI and a repository-pinned browser Mermaid asset; a successful mdBook build alone does not prove that browser-side Mermaid source renders correctly.

## Goals / Non-Goals

**Goals:**

- Establish a repeatable, reviewable method for improving every published page without flattening the distinct pattern, architecture, principle, practice, and guide formats.
- Make diagrams carry specific lessons: responsibilities and allowed dependencies in structural views; ordering, decisions, results, and failures in behavioral views.
- Keep prose, pseudocode, diagrams, runnable examples, and rubrics mutually traceable.
- Leave templates, contributor guidance, and verification steps that prevent regression to minimal explanations and diagrams.

**Non-Goals:**

- No uniform page length, fixed paragraph count, or diagram quota for every individual principle.
- No parallel “deep dive” pages, new canonical topics, or changes to the established section order unless a template itself is intentionally clarified.
- No visual redesign, new Mermaid theme, interactive diagram feature, or runtime dependency for readers.
- No rewriting of technically sound examples merely to match new wording; code changes remain limited to demonstrated prose/code drift.

## Decisions

**Decision 1: Calibrate on representative exemplars before the repository-wide rollout.**

- What: First enrich one behavioral pattern (`strategy`), one system architecture (`event-driven`), one principle category with closely related trade-offs (`distributed-systems`), one mixed or architecture capstone, and `guides/selection.md`. Review these as exemplars, encode the resulting conventions in templates and `guides/CONTRIBUTING.md`, then apply them pillar by pillar.
- Why: A small cross-pillar sample exposes differences in learning needs before dozens of pages inherit a weak format. It also provides concrete before/after references for reviewers.
- Alternative considered: Rewrite files alphabetically — rejected because it delays terminology and notation decisions and makes cross-pillar consistency harder.
- Alternative considered: Update all templates first without examples — rejected because abstract rules alone would repeat the current ambiguity about what “clear” and “detailed enough” mean.

**Decision 2: Use learning-question-driven diagram pairs, not a single mandatory Mermaid type.**

- What: Pattern pages retain or replace their structural diagram with a role-and-relationship view and add a behavioral view for a representative call, transition, or traversal. Architecture pages separate deployment/topology concerns from runtime or failure flows where combining them would be crowded. Capstones receive an end-to-end workflow tied to constraints and rubric items. Principle categories and guides receive relationship or decision visuals only when they clarify something prose and tables do not.
- Why: Static arrows are good at ownership and dependencies; sequence, state, and decision views are better at time and causality. Choosing by learning question avoids replacing one simplistic diagram with an overloaded one.
- Alternative considered: Require `sequenceDiagram` everywhere — rejected because state machines, object composition, dependency rings, and selection decisions need different semantics.
- Alternative considered: One comprehensive diagram per page — rejected because mixing structure, normal flow, retries, and deployment boundaries creates unreadable canvases.

**Decision 3: Use conservative Mermaid notation and explicit reading aids.**

- What: Prefer stable `flowchart`, `sequenceDiagram`, `stateDiagram-v2`, and simple class-relation syntax supported by the repository's rendering path. Use meaningful node IDs, visible participant names, labeled arrows, subgraphs for boundaries, and branch labels for alternatives. Avoid relying on color alone or on newly introduced Mermaid features. Add a short “how to read” sentence and a numbered walkthrough beside each nontrivial diagram.
- Why: The same source must work in Markdown, local mdBook, and GitHub Pages in light and dark themes. Text equivalents keep the lesson available when scripts are disabled and make review possible without visual inference.
- Alternative considered: Rich styling, icons, and extensive custom classes — rejected because they increase theme and renderer risk without necessarily improving comprehension.

**Decision 4: Enrich within existing canonical sections and preserve concise overlaps.**

- What: Put mechanism explanations beside the existing motivation, structure, scenario, trade-off, and self-check sections. Link each diagram to the surrounding example using the same participant names. When basic and complex scenarios differ, add an explicit role-mapping handoff; make recaps synthesize rather than repeat intent, and consolidate duplicated misuse/review-signal prose without removing required sections. Expand principle entries with compact before/after reasoning and concrete consequences, convert plain-text related references to working links, and retain summary-plus-canonical-link treatment for architecture overlaps. Improve overviews and guides as routers, not duplicate textbooks, and keep `README.md` and `index.md` aligned.
- Why: This preserves navigation and template compliance while making every required section do instructional work. It also avoids repetition within pages and the duplication forbidden by the existing explanation and organization specs.
- Alternative considered: Append a generic “More Detail” section to every page — rejected because it separates related reasoning from the section where readers need it.

**Decision 5: Combine a page-level quality matrix with mechanical and rendered verification.**

- What: Track each canonical page through prose, structural visual, behavioral visual where required, links, and final review. Use inventory checks to prove that all 73 reader-facing sources, 68 mdBook entries, 23 patterns, 13 architectures, 110 principles, 6 capstones, and 92 examples remain present. Run existing gallery/example checks, internal-link validation, `mdbook build`, and a headless-browser Mermaid error sweep against the built site using the repository's actual Mermaid asset. Inspect complex diagrams in both themes and a narrow viewport for clipping and legibility. Add a repeatable documentation-check command only if the render sweep cannot be run clearly with existing commands; any helper is development-only.
- Why: Checklists catch missing instructional substance; automated checks catch omissions, broken links, invalid source, and regressions in examples. Browser rendering covers the gap left by mdBook preprocessing.
- Alternative considered: Manual visual sampling only — rejected because a repository-wide change needs exhaustive syntax/error detection even though pedagogical review remains page by page.
- Alternative considered: Treat `mdbook build` as sufficient Mermaid validation — rejected because browser-side parse failures can survive a successful site build.

## Risks / Trade-offs

- [Risk] Rewriting all 110 principles creates verbose, repetitive entries → Mitigation: use compact cause-and-effect improvements per entry and category-level relationship diagrams; reserve long walkthroughs for canonical pattern and architecture pages.
- [Risk] More diagrams produce visual overload → Mitigation: require each visual to answer a distinct learning question, split structure from behavior, and reject diagrams that only repeat lists.
- [Risk] New Mermaid syntax works in one renderer but fails in another → Mitigation: use conservative syntax and validate with the built site's pinned browser asset in both available theme modes; avoid unnecessary styling.
- [Risk] Prose, diagrams, and code drift apart → Mitigation: use shared participant names, trace expected outcomes during page review, and keep the existing gallery and 92-example verification gates.
- [Risk] Editorial enrichment accidentally changes technical meaning → Mitigation: preserve correct existing guidance, review high-risk concurrency/payment/consistency claims explicitly, and link rather than re-teach overlapping canonical topics.
- [Risk] Large diffs become difficult to review → Mitigation: land in exemplar, pattern, architecture, principles/practice, guides, and final-verification batches with the page matrix updated after each batch.
- Trade-off: Structure-plus-behavior diagrams increase page length and maintenance effort, but they make causality visible and provide better review targets than a single minimal flowchart.

## Migration Plan

No content or deployment migration is required. Begin with the exemplar batch and contributor conventions, then proceed through patterns, architecture, principles and practice, and finally guides and landing pages. Edit only canonical files under `content/` plus their genuine guide/root counterparts; leave symlinked views untouched. Each batch must pass its page-level checklist and Mermaid rendering before the next begins.

Final rollout is a normal Markdown deployment through the existing GitHub Pages workflow. Rollback is a revert of the affected Markdown and documentation-check files; no generated `site/` output will be hand-edited and no data, API, or example state requires restoration.

## Open Questions

None. Renderer availability for local headless verification is a tooling detail that can be resolved during implementation without changing the requirements or rollout approach.
