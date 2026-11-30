# Tasks

## 1. Scaffold and conventions

- [x] 1.1 Create repo layout `patterns/creational|structural|behavioral/`, `examples/elixir|dart|go|rust/`, `guides/`, root `README.md` stub and verify directories and stub README exist.
- [x] 1.2 Write pattern page template and one filled example outline (Strategy) with Mermaid diagram and verify template renders and all required headings are present.
- [x] 1.3 Write per-language example skeletons with run READMEs (`mix run`, `dart run`, `go run`, `cargo run`) and verify each skeleton command runs and prints expected stub output.
- [x] 1.4 Write `guides/CONTRIBUTING.md` originality rules and inspiration-sources list and verify guide states no-paste rule and lists refactoring.guru and GeeksforGeeks as inspiration only.

## 2. Pilot patterns end-to-end

- [x] 2.1 Author Singleton + Strategy pages with original prose, diagrams, consequences, usage guidance and verify both follow template and pass a verbatim-overlap review against reference sites.
- [x] 2.2 Implement Singleton + Strategy examples in Elixir, Dart, Go, Rust with role-mapping comments and verify each of the 8 runs successfully with matching scenario outcome.
- [x] 2.3 Add exercises/self-checks for pilot patterns and root README links and verify links resolve and answers are stored separately.

## 3. Creational patterns rollout

- [x] 3.1 Author Factory Method, Abstract Factory, Builder, Prototype pages (original prose + Mermaid + consequences) and verify each matches template and covers intent/motivation/structure/consequences/usage.
- [x] 3.2 Implement the 4 creational examples × 4 languages (16 programs) with shared scenario per pattern and verify all run via documented commands with expected output.
- [x] 3.3 Add creational category overview (`patterns/creational/README.md`) distinguishing the 5 patterns and verify it links all 5 pages without dead links.

## 4. Structural patterns rollout

- [x] 4.1 Author Adapter, Bridge, Composite, Decorator, Facade, Flyweight, Proxy pages and verify template conformance plus when/when-not guidance per pattern.
- [x] 4.2 Implement the 7 structural examples × 4 languages (28 programs) and verify each runs and role-mapping comments reference the structure diagram.
- [x] 4.3 Add structural category overview with comparison notes (e.g., Adapter vs Facade vs Proxy) and verify links and table accuracy against pattern pages.

## 5. Behavioral patterns rollout

- [x] 5.1 Author Chain of Responsibility, Command, Interpreter, Iterator, Mediator pages and verify template conformance and originality review.
- [x] 5.2 Implement those 5 behavioral examples × 4 languages (20 programs) and verify all run with matching outcomes.
- [x] 5.3 Author Memento, Observer, State, Strategy (full), Template Method, Visitor pages — Strategy upgraded from pilot if needed — and verify all 6 match template.
- [x] 5.4 Implement those 6 behavioral examples × 4 languages (24 programs, minus Strategy pilot already done — finish remainder) and verify all run.
- [x] 5.5 Add behavioral category overview with Strategy vs State vs Template Method comparison and verify links.

## 6. Navigation and study guides

- [x] 6.1 Write root README index with all 23 patterns, categories, and suggested study order and verify every link resolves to an existing page.
- [x] 6.2 Write pattern-selection guide (problem type → candidates) and confused-pair tables and verify each rule routes to existing patterns with reasons.
- [x] 6.3 Add per-pattern exercises/self-checks for all non-pilot patterns and verify each page has at least one exercise and 2-3 questions with separate answers.

## 7. Final verification

- [x] 7.1 Run full link check across README, guides, and all 23 pattern pages and verify zero dead links.
- [x] 7.2 Run all 92 examples via documented commands and verify each exits successfully with documented output.
- [x] 7.3 Run `openspec validate --change design-pattern-study-resource --strict` and verify no errors.
