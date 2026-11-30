# study-navigation Specification

## Purpose

Helps learners navigate the catalog, choose between similar patterns, and self-test understanding through paths, comparisons, and per-pattern exercises.

## Requirements

### Requirement: Root index and learning paths
The repo SHALL provide a root README index linking all patterns and a suggested study order from simple to advanced.

#### Scenario: New learner entry
- **WHEN** a new learner opens the root README
- **THEN** they find links to all three categories, all 23 patterns, and a numbered suggested study order

#### Scenario: No dead links
- **WHEN** a maintainer checks every link in the README and guides
- **THEN** each link resolves to an existing page in the repo

### Requirement: Comparison and selection guides
Guides SHALL compare commonly confused patterns and state WHEN to choose each one.

#### Scenario: Confused pair lookup
- **WHEN** a learner opens the comparison guide for Factory Method vs Abstract Factory vs Builder, or Adapter vs Facade vs Proxy, or Strategy vs State vs Template Method
- **THEN** the guide shows a table of differences and a WHEN-to-choose rule for each

#### Scenario: Selection flow
- **WHEN** a learner follows the pattern-selection guide from problem type
- **THEN** it routes to the relevant category and 2-3 candidate patterns with reasons

### Requirement: Per-pattern exercises and self-checks
Each pattern SHALL include at least one exercise and a self-check with answers kept separate.

#### Scenario: Learner practices
- **WHEN** a learner reads a pattern page footer
- **THEN** they find an exercise task plus 2-3 self-check questions with answers in a collapsed section or separate answers file

### Requirement: Originality and contribution rules
The repo SHALL document that content is original, list inspiration sources once, and define contribution rules forbidding copied text.

#### Scenario: Contributor review
- **WHEN** a contributor adds a new page or example
- **THEN** the contribution guide requires original wording, fresh diagrams, and a declaration that no reference-site content was pasted
