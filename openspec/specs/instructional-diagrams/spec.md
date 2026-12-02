# instructional-diagrams Specification

## Purpose

Defines the teaching quality, clarity, accessibility, and rendering requirements for Mermaid diagrams used throughout the study catalog and its reader guides.

## Requirements

### Requirement: Diagrams answer explicit learning questions
Every pattern and architecture page SHALL include a labeled structural visual whose participants, responsibilities, boundaries, and relationships match the page's explanation, and SHALL state what the reader should learn from it.

#### Scenario: Reader studies a pattern structure
- **WHEN** a reader opens any GoF pattern page
- **THEN** the visual identifies the client or caller, the pattern's abstraction, and its concrete participants, with relationship labels and a nearby explanation of their responsibilities

#### Scenario: Reader studies an architecture structure
- **WHEN** a reader opens any application or system architecture page
- **THEN** the visual shows the relevant deployable, layer, module, service, or data boundaries and explains which dependencies or communications are allowed

### Requirement: Diagrams expose behavior over time
Pattern pages SHALL visualize a representative collaboration or transition, architecture complex scenarios SHALL visualize a request, event, scaling, or failure walkthrough, and capstone pages SHALL visualize the end-to-end workflow their rubric evaluates.

#### Scenario: Pattern interaction is traceable
- **WHEN** a learner follows a pattern's behavioral visual beside its example or scenario
- **THEN** the learner can trace the trigger, delegation order, returned result, and an important alternative or failure path using the same participant names as the prose

#### Scenario: Architecture stress behavior is traceable
- **WHEN** a learner follows an architecture complex scenario
- **THEN** the visual and narrative show the initiating event, ordered interactions, relevant decision point, and failure or scaling response rather than only a static topology

#### Scenario: Capstone workflow is reviewable
- **WHEN** a reviewer compares a capstone workflow visual with its required patterns and rubric
- **THEN** each required pattern has a visible responsibility in the workflow and the visual exposes the constraints or failure behavior the rubric checks

### Requirement: Relationship and decision visuals add non-redundant insight
Principle category pages, category overviews, landing pages, and guides SHALL use a visual whenever a relationship, lifecycle, comparison, or selection process is difficult to understand from the text alone, and SHALL NOT add a diagram that merely restates a list of links.

#### Scenario: Selection guide explains a choice
- **WHEN** a reader uses the canonical selection guide for a commonly confused group
- **THEN** a decision-oriented visual or equivalent structured comparison shows the distinguishing questions and routes each answer to a canonical page

#### Scenario: Principle relationships need a visual
- **WHEN** principles in a category form a lifecycle, dependency, trade-off, or layered relationship that prose alone obscures
- **THEN** the category page provides a labeled visual plus a concise reading guide without replacing the individual principle entries

### Requirement: Visuals remain legible and accessible
Each diagram SHALL use meaningful names, labeled non-obvious arrows, consistent terminology, and a nearby text equivalent or walkthrough; complex material SHALL be split into focused views when one canvas would obscure the lesson.

#### Scenario: Reader cannot render Mermaid
- **WHEN** a reader views the Markdown source or Mermaid is unavailable
- **THEN** adjacent prose communicates the same participants, sequence, decision, and outcome needed to understand the concept

#### Scenario: Diagram uses special notation
- **WHEN** a diagram contains subgraphs, dashed lines, colors, branches, loops, or failure paths
- **THEN** the caption, labels, legend, or walkthrough explains their meaning without requiring the reader to infer it

### Requirement: Diagram changes preserve coverage and render successfully
Enrichment SHALL preserve every existing concept, scenario, and canonical diagram path, and every Mermaid block in published content SHALL render successfully in the mdBook site.

#### Scenario: Documentation build validates diagrams
- **WHEN** a maintainer builds the mdBook site after the enrichment
- **THEN** all Mermaid blocks render without syntax errors, missing participants, clipped critical labels, or broken links to their surrounding sections

#### Scenario: Existing material is retained
- **WHEN** a maintainer compares the enriched catalog with its previous version
- **THEN** no pattern, architecture, principle, capstone, example, or substantive scenario has been removed or replaced by a less informative visual
