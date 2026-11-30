# Spec Delta

## MODIFIED Requirements

### Requirement: Root index and learning paths
The repo SHALL provide one unified root landing (shared by `README.md` and `index.md`) that routes to design patterns, architecture, and principles plus practice and guides, with a suggested study order from simple to advanced.

#### Scenario: New learner entry
- **WHEN** a new learner opens the root landing
- **THEN** they find links to all three pillars, all 23 patterns, all architecture tracks, the principles catalog, practice capstones, and a numbered suggested study order in one consistent layout

#### Scenario: No dead links
- **WHEN** a maintainer checks every link in the unified landing and guides
- **THEN** each link resolves to an existing canonical page in `content/` or its declared mapping, with moved paths covered by redirects

### Requirement: Comparison and selection guides
Guides SHALL compare commonly confused items in each pillar and state WHEN to choose each one, with exactly one canonical comparison/selection page per pillar.

#### Scenario: Confused pair lookup
- **WHEN** a learner opens the comparison guide for Factory Method vs Abstract Factory vs Builder, or Adapter vs Facade vs Proxy, or Strategy vs State vs Template Method
- **THEN** the guide shows a table of differences and a WHEN-to-choose rule for each

#### Scenario: Selection flow
- **WHEN** a learner follows the pattern-selection guide from problem type
- **THEN** it routes to the relevant category and 2-3 candidate patterns with reasons

#### Scenario: Single canonical guide per pillar
- **WHEN** a maintainer lists comparison and selection guides
- **THEN** there is exactly one canonical guide for patterns, one decision guide for architecture, and one usage path for principles, each linked from the unified landing with no competing duplicates
