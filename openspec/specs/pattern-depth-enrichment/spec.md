# pattern-depth-enrichment Specification

## Purpose

Extends each GoF pattern page with basic, complex, and anti-pattern layers so learners can rehearse real-world edge cases and failure modes.

## Requirements

### Requirement: Three-layer depth per GoF pattern
Every GoF pattern SHALL include, within its standard page, a basic recap, a complex scenario with edge cases, and an anti-pattern / failure-mode section.

#### Scenario: Depth coverage check
- **WHEN** a maintainer lists standard pattern files under `patterns/*/`
- **THEN** each of the 23 patterns contains basic recap, complex scenario, and anti-pattern / failure-mode sections, and no companion depth page is required

#### Scenario: Layered structure
- **WHEN** a learner opens any standard pattern page
- **THEN** the page shows basic recap, complex scenario, and anti-pattern sections in that order

### Requirement: Complex scenarios expose real edge cases
Each complex scenario SHALL include at least two edge cases drawn from concurrency, retries, ordering, memory pressure, or partial failure, with a language-agnostic pseudocode sketch.

#### Scenario: Edge-case presence
- **WHEN** a learner reads a complex scenario
- **THEN** the page names at least two concrete edge cases and shows a non-runnable pseudocode sketch

### Requirement: Anti-patterns are explicit
Each standard pattern page SHALL state what misuse looks like and how to recognize it in review.

#### Scenario: Misuse review
- **WHEN** a learner reads an anti-pattern section
- **THEN** the page names the misuse symptom and a review signal for spotting it
