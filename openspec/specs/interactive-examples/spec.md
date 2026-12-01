# interactive-examples Specification

## Purpose

Gives learners runnable hands-on examples of every pattern in Elixir, Dart, Go, and Rust sharing one scenario per pattern so behavior can be compared across languages.

## Requirements

### Requirement: Four-language example parity
Each pattern SHALL have one runnable example in each of Elixir, Dart, Go, and Rust implementing the same scenario and observable outcome.

#### Scenario: Same scenario across languages
- **WHEN** a learner runs the four examples for one pattern
- **THEN** each prints or asserts the same scenario outcome described in the pattern page

#### Scenario: Missing language is visible
- **WHEN** a pattern lacks an example in any of the four languages
- **THEN** its example index marks that language as TODO rather than linking a different scenario

### Requirement: Standard example layout and run commands
Examples SHALL live under `examples/<lang>/<pattern>/` with a README stating prerequisites and one run command per language.

#### Scenario: Learner runs an example
- **WHEN** a learner follows the README command for Elixir (`mix run`), Dart (`dart run`), Go (`go run`), or Rust (`cargo run`)
- **THEN** the example executes without extra setup beyond the documented toolchain install

#### Scenario: Layout is predictable
- **WHEN** a learner browses `examples/`
- **THEN** every pattern directory exists under each language folder using kebab-case pattern names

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

### Requirement: Examples stay working
Every example SHALL pass its language toolchain check (compile or run) before the change is considered complete.

#### Scenario: Verification run
- **WHEN** a maintainer runs the documented command for an example
- **THEN** it exits successfully and produces the documented expected output
