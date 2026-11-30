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

### Requirement: Examples are original and minimal
Examples SHALL be small original programs written for study, not ports of reference-site code, and each SHALL include comments mapping code to pattern roles.

#### Scenario: Role mapping check
- **WHEN** a learner reads any example entry file
- **THEN** comments identify which type or function plays each pattern role from the structure diagram

### Requirement: Examples stay working
Every example SHALL pass its language toolchain check (compile or run) before the change is considered complete.

#### Scenario: Verification run
- **WHEN** a maintainer runs the documented command for an example
- **THEN** it exits successfully and produces the documented expected output
