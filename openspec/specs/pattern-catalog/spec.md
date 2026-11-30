# pattern-catalog Specification

## Purpose

Provides the structured study catalog that teaches all 23 GoF patterns with original explanations, uniform pages, and category guidance so learners can compare and select patterns.

## Requirements

### Requirement: Uniform pattern page template
Each pattern page SHALL follow one template with intent, motivation scenario, structure diagram, consequences, and when-to-use guidance.

#### Scenario: Learner opens any pattern page
- **WHEN** a learner opens any of the 23 pattern pages
- **THEN** the page contains intent, motivation, structure, consequences, and usage guidance in the same order

#### Scenario: Original wording
- **WHEN** a reviewer compares a pattern page against refactoring.guru and GeeksforGeeks sources
- **THEN** no paragraph is copied verbatim and inspiration sources are listed separately

### Requirement: Complete 23-pattern coverage
The catalog SHALL cover all 23 GoF patterns grouped as Creational 5, Structural 7, Behavioral 11.

#### Scenario: Catalog completeness check
- **WHEN** a learner lists files under `patterns/`
- **THEN** Factory Method, Abstract Factory, Builder, Prototype, Singleton, Adapter, Bridge, Composite, Decorator, Facade, Flyweight, Proxy, Chain of Responsibility, Command, Interpreter, Iterator, Mediator, Memento, Observer, State, Strategy, Template Method, and Visitor each have a page

#### Scenario: Category overviews exist
- **WHEN** a learner opens a category overview
- **THEN** Creational, Structural, and Behavioral each explain their shared purpose and list member patterns with one-line distinctions

### Requirement: Fresh structure diagrams
Each pattern page SHALL include an original structure diagram authored as Mermaid or ASCII, not copied from reference sites.

#### Scenario: Diagram renders from source
- **WHEN** a learner views a pattern page source
- **THEN** the diagram is defined inline as Mermaid or ASCII text that renders without external image assets

### Requirement: Consequences and usage guidance
Each pattern page SHALL state trade-offs and WHEN to use versus WHEN NOT to use the pattern.

#### Scenario: Selection decision
- **WHEN** a learner reads the consequences section of a pattern
- **THEN** the page lists at least one benefit, one cost, one use-when case, and one avoid-when case
