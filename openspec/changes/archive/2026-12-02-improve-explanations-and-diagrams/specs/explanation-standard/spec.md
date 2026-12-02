# Spec Delta

## ADDED Requirements

### Requirement: Explanations connect problems to mechanisms
Every pattern, architecture, and principle explanation SHALL connect the motivating problem and constraints to the concept's mechanism, then to a concrete outcome, rather than presenting definitions and recommendations as disconnected facts.

#### Scenario: Learner can explain cause and effect
- **WHEN** a learner reads any pattern or architecture page from motivation through its primary example
- **THEN** the page explains which problem exists without the concept, how each participant or boundary addresses it, and why the resulting behavior follows

#### Scenario: Principle shows its practical mechanism
- **WHEN** a learner reads any principle entry
- **THEN** the rationale and example show a concrete decision, its consequence, and the failure or trade-off the principle is intended to manage

### Requirement: Examples provide traceable walkthroughs
Every concrete example or complex scenario SHALL identify its starting conditions, important actors or inputs, ordered steps, observable result, and at least one meaningful alternative, edge case, or failure response appropriate to the topic.

#### Scenario: Reader follows a worked example
- **WHEN** a reader compares an example's narrative, pseudocode, or runnable-code link with its expected outcome
- **THEN** the reader can trace how the named inputs and participant interactions produce that outcome without inventing missing steps

#### Scenario: Basic and complex examples maintain continuity
- **WHEN** a lesson moves from its introductory example to a different complex scenario or runnable example
- **THEN** the page explicitly maps the corresponding roles and explains which constraint changes between the scenarios

#### Scenario: Capstone connects constraints to design choices
- **WHEN** a learner reads a capstone brief, solution sketch, and rubric
- **THEN** each major design choice is tied to a stated constraint and the rubric identifies observable evidence that the choice works

### Requirement: Decision guidance is comparative and actionable
Use, avoid, trade-off, and selection guidance SHALL name the constraints that change the recommendation and SHALL contrast plausible alternatives instead of relying on generic benefits or unconditional rules.

#### Scenario: Reader chooses between similar concepts
- **WHEN** a reader compares commonly confused patterns, architecture styles, or principles
- **THEN** the guidance identifies the deciding constraints, explains why each candidate fits or fails, and links to the canonical detailed treatment

#### Scenario: Recommendation has a boundary
- **WHEN** a page recommends a technique with operational, consistency, security, performance, or team-cost implications
- **THEN** it also states when the recommendation stops applying and what safer or simpler alternative to consider

### Requirement: Published pages support a coherent learning path
Reader-facing landing pages, category overviews, practice pages, and guides SHALL state their purpose, orient the reader to prerequisites or prior concepts where needed, and direct the next action without duplicating canonical material.

#### Scenario: Reader enters through any overview or guide
- **WHEN** a reader opens a published landing page, category overview, practice index, language example index, or guide
- **THEN** the page explains what it helps accomplish, how to use its contents, and where to go for the canonical lesson or runnable example

#### Scenario: Reader finishes a lesson
- **WHEN** a learner reaches the end of a pattern or architecture lesson
- **THEN** an exercise, self-check, or reflection prompt requires applying or contrasting the concept rather than only recalling its definition
