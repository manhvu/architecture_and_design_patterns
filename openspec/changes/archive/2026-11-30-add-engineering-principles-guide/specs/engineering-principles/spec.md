# Spec Delta

## Purpose

Provides a categorized, navigable reference of software engineering, architecture, design, and development principles that complements the pattern and architecture catalogs for learners and contributors.

## ADDED Requirements

### Requirement: Categorized coverage of all principles
The guide SHALL list all 110 principles grouped under the 11 agreed categories (SOLID; general design; architecture; distributed systems; performance and resources; security; testing and quality; API and protocol; development and project management; functional programming; BEAM/OTP), with each category as a distinct heading.

#### Scenario: Complete catalog
- **WHEN** a maintainer counts the principle entries in the guide
- **THEN** exactly 110 entries exist across the 11 categories with no duplicates or omissions

#### Scenario: Category headings present
- **WHEN** a reader scans the guide
- **THEN** each of the 11 categories appears as a heading in the agreed order

### Requirement: Principle entry format
Each principle entry SHALL include its number, a bolded name, and a concise one-to-two sentence explanation written in original wording.

#### Scenario: Entry shape
- **WHEN** a reader opens any principle entry
- **THEN** it displays the principle number, its name in bold, and a short explanation

### Requirement: Site and repo navigation
The principles guide SHALL be registered in `docs/SUMMARY.md` under the Guides section and linked from the root README guide list.

#### Scenario: Guide is reachable
- **WHEN** a maintainer inspects `docs/SUMMARY.md` and `README.md`
- **THEN** a Principles entry exists under Guides in SUMMARY and a link exists in README

### Requirement: Original wording
The guide SHALL use original wording and SHALL NOT reproduce verbatim text from external reference sources.

#### Scenario: Originality review
- **WHEN** a contributor reviews the guide
- **THEN** every explanation is authored from scratch with no pasted source text