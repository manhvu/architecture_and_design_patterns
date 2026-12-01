# Spec Delta

## REMOVED Requirements

### Requirement: Examples are original and minimal
**Reason**: Replaced by the scenario-faithful requirement, which requires examples to implement the documented complex scenario and edge cases instead of staying minimal.
**Migration**: Use "Examples are original and scenario-faithful".

## ADDED Requirements

### Requirement: Examples are original and scenario-faithful
Examples SHALL be original programs written for study, not ports of reference-site code, and each SHALL include comments mapping code to pattern roles. Each example SHALL implement the complex scenario documented on its pattern page, including at least two of its documented edge cases (concurrency, retries, ordering, memory pressure, or partial failure), rather than only the basic happy path. Examples SHALL remain single-file, single-command runnable programs.

#### Scenario: Role mapping check
- **WHEN** a learner reads any example entry file
- **THEN** comments identify which type or function plays each pattern role from the structure diagram

#### Scenario: Complex scenario coverage
- **WHEN** a learner compares an example against its pattern page's Complex Scenario section
- **THEN** the example's code and output exercise at least two of the documented edge cases

#### Scenario: Runnability preserved
- **WHEN** a maintainer runs the documented command for an enriched example
- **THEN** it executes successfully and prints or proves the documented expected outcome

### Requirement: Examples publish captured output
Each example SHALL declare an expected output block that the HTML gallery generator can capture and display alongside its source.

#### Scenario: Output capture
- **WHEN** the gallery generator runs an example
- **THEN** its captured stdout matches the declared expected output for that example