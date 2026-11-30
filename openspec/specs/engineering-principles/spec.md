# engineering-principles Specification

## Purpose

Provides a categorized, navigable reference of software engineering, architecture, design, and development principles that complements the pattern and architecture catalogs for learners and contributors.

## Requirements

### Requirement: Per-category file layout
The principles guide SHALL be organized as a folder `principles/` containing an index page plus one markdown file per category, for a total of 11 category files, one per agreed category.

#### Scenario: Folder layout
- **WHEN** a maintainer lists `principles/`
- **THEN** an index file and exactly 11 category files exist, one for each agreed category

### Requirement: Categorized coverage of all principles
The guide SHALL list all 110 principles grouped under the 11 agreed categories (SOLID; general design; architecture; distributed systems; performance and resources; security; testing and quality; API and protocol; development and project management; functional programming; BEAM/OTP), with each category in its own file and principles in the agreed order.

#### Scenario: Complete catalog
- **WHEN** a maintainer counts the principle entries across the category files
- **THEN** exactly 110 entries exist across the 11 categories with no duplicates or omissions

#### Scenario: Category headings present
- **WHEN** a reader scans a category file
- **THEN** its category appears as a heading in the agreed order

#### Scenario: Category files present
- **WHEN** a reader browses `principles/`
- **THEN** each of the 11 categories has its own file in the agreed order

### Requirement: Principle entry format
Each principle entry SHALL be a full section including its number and bolded name, a definition, rationale, a concrete example, an anti-pattern or failure mode, and related principles, all in original wording.

#### Scenario: Entry shape
- **WHEN** a reader opens any principle entry
- **THEN** it displays the principle number, its name in bold, and a full section

#### Scenario: Section completeness
- **WHEN** a reader opens any principle entry
- **THEN** it contains a definition, rationale, example, anti-pattern or failure mode, and related principles

### Requirement: Site and repo navigation
The principles guide SHALL be reachable via an index page registered in `docs/SUMMARY.md` under Guides, with each category file also listed there, and linked from the root README guide list.

#### Scenario: Guide is reachable
- **WHEN** a maintainer inspects `docs/SUMMARY.md` and `README.md`
- **THEN** the index and all 11 category pages are reachable from the site navigation and README

### Requirement: Original wording
The guide SHALL use original wording and SHALL NOT reproduce verbatim text from external reference sources.

#### Scenario: Originality review
- **WHEN** a contributor reviews the guide
- **THEN** every explanation is authored from scratch with no pasted source text