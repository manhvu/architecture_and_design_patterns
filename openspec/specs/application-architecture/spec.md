# application-architecture Specification

## Purpose

Teaches the six application architecture patterns as code-organization choices with dependency rules and small illustrative snippets.

## Requirements

### Requirement: Six application pattern pages
The tutorial SHALL provide one page per application pattern under `architecture/application/` for Layered, Hexagonal, Onion, Clean, Vertical Slice, and MVC-MVVM-MVP.

#### Scenario: Learner opens application track
- **WHEN** a learner lists files under `architecture/application/`
- **THEN** each of the six patterns has a page with structure, rules, and a snippet

### Requirement: Uniform page structure with rules
Each application page SHALL state the dependency rule, show a Mermaid structure diagram, and include a pseudocode snippet of the key boundary.

#### Scenario: Rule is testable from the page
- **WHEN** a learner reads any application pattern page
- **THEN** the page shows allowed dependency direction, a diagram rendering from text, and a snippet illustrating the boundary

### Requirement: UI patterns grouped honestly
The MVC-MVVM-MVP page SHALL compare the three UI variants in one table instead of claiming they are identical.

#### Scenario: UI choice
- **WHEN** a learner reads the MVC-MVVM-MVP page
- **THEN** the page shows a table of what each variant separates and WHEN to choose it
