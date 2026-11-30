# explanation-standard Specification

## Purpose

Establishes one enriched explanation format shared by every pattern, architecture, and principle entry so content is easy to follow and uniformly thorough.

## Requirements

### Requirement: Shared enriched explanation format
Every pattern, architecture, and principle item SHALL use one shared explanation shape covering intent/definition, motivation, structure, consequences/trade-offs, when-to-use and when-not-to-use, concrete example, a complex scenario with edge cases for pattern and architecture items, anti-pattern or failure mode, and related items, with exercises or self-checks where the pillar already requires them.

#### Scenario: Reader opens any item
- **WHEN** a reader opens any pattern page, architecture page, or principle entry
- **THEN** they find the same section order and every required section present, with pattern and architecture pages also containing a complex scenario with edge cases, and cross-links to related items

#### Scenario: Template conformance check
- **WHEN** a maintainer checks a page against the shared format
- **THEN** missing or misordered sections are reported as failures, not style suggestions

### Requirement: Backfill bar for thin entries
All existing thin entries SHALL be expanded to the shared format without losing their current coverage, examples, or diagrams.

#### Scenario: Thin principle expanded
- **WHEN** a reader opens a previously terse principle entry
- **THEN** it contains definition, rationale, example, anti-pattern, and related links at the same depth as surrounding entries

#### Scenario: No coverage loss during enrichment
- **WHEN** a maintainer counts patterns, architecture pages, principles, diagrams, examples, and merged depth scenarios before and after enrichment
- **THEN** counts are unchanged or higher and every prior example, diagram, and depth scenario still exists at its canonical path or a mapped replacement

### Requirement: Canonical-place rule for overlaps
Overlapping topics SHALL be taught canonically in one pillar and referenced from the other, never duplicated in full.

#### Scenario: Architecture topic cited from principles
- **WHEN** a reader opens a principle that overlaps an architecture pattern (for example Hexagonal, Clean, Onion, CQRS, or Event Sourcing)
- **THEN** the principle entry states its rule briefly and links to the canonical architecture page for the full treatment

#### Scenario: No full duplication
- **WHEN** a maintainer searches for duplicate full treatments of the same topic across pillars
- **THEN** at most one canonical full treatment exists and all other mentions are summaries with cross-links
