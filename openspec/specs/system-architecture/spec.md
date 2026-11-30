# system-architecture Specification

## Purpose

Teaches the seven system and distributed patterns as deployment and communication choices with topology and operational trade-offs.

## Requirements

### Requirement: Seven system pattern pages
The tutorial SHALL provide one page per system pattern under `architecture/system/` for Monolithic, Modular Monolith, Microservices, Event-Driven, Serverless, SOA, and CQRS-Event-Sourcing.

#### Scenario: Learner opens system track
- **WHEN** a learner lists files under `architecture/system/`
- **THEN** each of the seven patterns has a page with topology, communication, and trade-offs

### Requirement: Topology and operability per page
Each system page SHALL show a Mermaid topology diagram and state scaling, deployment-unit, data-ownership, and failure-mode trade-offs.

#### Scenario: Operability review
- **WHEN** a learner reads any system pattern page
- **THEN** the page states the deployment unit, how services communicate, and at least one scaling benefit and one operational cost

### Requirement: Async and data patterns stay distinct
The Event-Driven page SHALL describe broker-based async delivery and the CQRS-Event-Sourcing page SHALL separate read/write models from the event log.

#### Scenario: No conflation
- **WHEN** a learner compares the two pages
- **THEN** Event-Driven centers on events triggering decoupled services and CQRS-Event-Sourcing centers on separate read/write models with an immutable event log
