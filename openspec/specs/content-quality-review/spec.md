# Content Quality Review Specification

## Purpose

Defines the quality bar for a completed review pass over all study content, so any reader can verify editorial, structural, technical, and example quality uniformly across pillars.

## Requirements

### Requirement: Reviewed pages meet the editorial bar

Each reviewed markdown page SHALL use correct spelling and grammar, consistent terminology, ordered headings matching its pillar template, and valid Mermaid blocks that render without errors.

#### Scenario: Editorial check passes on a reviewed page

- **WHEN** a reviewer runs spelling, heading-order, and Mermaid render checks on a reviewed page
- **THEN** no typos, no out-of-order sections, and every diagram renders remain.

#### Scenario: Terminology stays consistent

- **WHEN** a reader compares the same term across two reviewed pages in different pillars
- **THEN** spelling, capitalization, and meaning match, with pillar-specific scope noted where it differs.

### Requirement: Reviewed pages follow their pillar template

Each pattern page SHALL contain all sections from `content/patterns/TEMPLATE.md`, each architecture page all sections from `content/architecture/TEMPLATE.md`, and each principle entry definition, rationale, example, anti-pattern, and related links.

#### Scenario: Template completeness holds

- **WHEN** a reviewer compares a reviewed page against its pillar template
- **THEN** every required section is present in order and none is empty or a placeholder.

### Requirement: Technical guidance is accurate and non-contradictory

Reviewed guidance on intent, trade-offs, when-to-use versus when-not-to-use, failure modes, and cross-pillar recommendations SHALL be technically correct and SHALL NOT contradict the canonical page it links to.

#### Scenario: Cross-pillar guidance agrees

- **WHEN** a principle summarizes an architecture pattern and links to the canonical architecture page
- **THEN** both pages recommend the same use and avoid conditions for the same constraints.

#### Scenario: Failure advice is safe

- **WHEN** a reader follows a reviewed retry, consistency, or isolation recommendation
- **THEN** the advice avoids known unsafe behavior such as blind payment retries or unbounded state growth.

### Requirement: Runnable examples match their documented outcome

Each pattern SHALL keep one runnable example per language under `examples/<lang>/<pattern>/` that passes its toolchain check and produces the outcome its pattern page documents.

#### Scenario: Examples stay green

- **WHEN** the reviewer runs each example with its documented command
- **THEN** every example compiles or runs successfully and prints or proves the documented outcome.

#### Scenario: Prose and code stay aligned

- **WHEN** a reader opens a reviewed pattern page and its linked example folders
- **THEN** file paths resolve, role-mapping comments are present, and the scenario described in prose matches the code scenario.

### Requirement: Links and navigation resolve to canonical places

All internal links from reviewed pages and guides SHALL resolve to an existing canonical path, overlapping topics SHALL link to their canonical pillar page, and every page SHALL remain reachable from the unified landing and `docs/SUMMARY.md`.

#### Scenario: No broken or duplicated navigation

- **WHEN** a link checker walks reviewed pages, `guides/selection.md`, and `docs/SUMMARY.md`
- **THEN** no link returns 404, no page is listed twice, and overlaps use summary-plus-link rather than full duplication.

### Requirement: Review stays bounded and records follow-ups

Reviewed content SHALL NOT introduce new pillars, patterns, or frameworks; any gap needing new material SHALL be recorded as an explicit follow-up instead of being built in this change.

#### Scenario: Scope discipline is observable

- **WHEN** a reviewer diffs a reviewed page against its pre-review version
- **THEN** changes are limited to corrections, clarifications, and alignment, with larger gaps listed in a follow-ups note rather than new sections or pages.
