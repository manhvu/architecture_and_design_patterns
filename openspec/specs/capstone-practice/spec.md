# capstone-practice Specification

## Purpose

Provides capstone exercises that combine multiple design and architecture patterns so learners practice applying them together under realistic constraints.

## Requirements

### Requirement: Capstone exercises with briefs and rubrics
The tutorial SHALL provide at least 6 capstone exercises under `practice/`, each with a scenario brief, constraint list, required pattern combination, and a self-check rubric.

#### Scenario: Capstone count and content
- **WHEN** a learner lists files under `practice/`
- **THEN** at least 6 capstones exist, each containing brief, constraints, required patterns, and rubric sections

#### Scenario: Multi-pattern requirement
- **WHEN** a learner opens any capstone
- **THEN** the brief names at least 3 patterns that must be applied together

### Requirement: Capstones span both tracks
Capstones SHALL cover design-pattern combinations and architecture-pattern combinations, with at least one mixed capstone.

#### Scenario: Track coverage
- **WHEN** a maintainer reviews capstone metadata
- **THEN** the set includes design-only, architecture-only, and mixed capstones

### Requirement: Self-check rubrics are objective
Each capstone SHALL include a rubric with observable pass/fail criteria a reviewer can check without running code.

#### Scenario: Rubric review
- **WHEN** a reviewer reads a capstone rubric
- **THEN** each criterion names an observable outcome and a pass/fail condition
