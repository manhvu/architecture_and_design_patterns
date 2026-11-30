# architecture-navigation Specification

## Purpose

Helps architects navigate both tracks, compare similar patterns, and choose based on team size, complexity, and scale.

## Requirements

### Requirement: Two-track index with study order
The tutorial SHALL provide a single architecture overview under the unified root landing linking all 13 pages grouped by application/system tracks with a suggested study order.

#### Scenario: New architect entry
- **WHEN** a new reader opens the architecture overview from the unified landing
- **THEN** they find links to all six application and seven system pages plus a numbered order

#### Scenario: No dead links
- **WHEN** a maintainer checks every link in the tutorial
- **THEN** each link resolves to an existing canonical page in `content/architecture` or its declared mapping, with moved paths covered by redirects

### Requirement: Comparison and decision guidance
The tutorial SHALL include exactly one canonical set of comparison tables for close pairs and one decision guide mapping situation to candidate patterns.

#### Scenario: Close-pair lookup
- **WHEN** a reader opens the comparisons for Hexagonal vs Onion vs Clean, or Layered vs Vertical Slice, or Modular Monolith vs Microservices, or EDA vs CQRS-Event-Sourcing
- **THEN** the guide shows differences and a WHEN-to-choose rule for each

#### Scenario: Situation routing
- **WHEN** a reader follows the decision guide from team size, complexity, or scaling need
- **THEN** it routes to 2-3 candidate patterns with reasons and notes allowed combinations
