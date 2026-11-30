# Spec Delta

## ADDED Requirements

### Requirement: Mermaid diagrams render
The built site SHALL render Mermaid diagrams: the mdBook output SHALL include the Mermaid runtime and an initializer so that ` ```mermaid ` code fences are displayed as diagrams rather than plain text.

#### Scenario: Build ships mermaid assets
- **WHEN** a contributor runs the documented build command
- **THEN** the output directory contains the Mermaid runtime and initializer scripts referenced by the site

#### Scenario: Diagram renders as diagram
- **WHEN** a visitor opens a page containing a Mermaid diagram
- **THEN** the diagram is rendered visually rather than shown as source text
