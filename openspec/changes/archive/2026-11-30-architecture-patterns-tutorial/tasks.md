# Tasks

## 1. Scaffold and template

- [x] 1.1 Create `architecture/application/`, `architecture/system/` layout with page template and verify template headings match design order.
- [x] 1.2 Add `architecture/README.md` skeleton with two-track headings and verify file exists with all track sections stubbed.

## 2. Application track

- [x] 2.1 Author Layered, Hexagonal, Onion pages with Mermaid diagrams and pseudocode snippets and verify each shows dependency rules and renders from text.
- [x] 2.2 Author Clean, Vertical Slice, MVC-MVVM-MVP pages with comparison table for UI variants and verify each follows the template and states trade-offs.

## 3. System track

- [x] 3.1 Author Monolithic, Modular Monolith, Microservices pages with topology diagrams and verify each states deployment unit, communication, and one benefit plus one cost.
- [x] 3.2 Author Event-Driven, Serverless, SOA pages with async/coordination notes and verify broker, FaaS, and ESB models are distinct.
- [x] 3.3 Author CQRS-Event-Sourcing page separating read/write models from the event log and verify it does not conflate with Event-Driven.

## 4. Navigation and verification

- [x] 4.1 Complete `architecture/README.md` index with all 13 links, study order, comparison tables, and decision guide and verify every link resolves.
- [x] 4.2 Link tutorial from root README and run full link check and verify zero dead links across new pages.
- [x] 4.3 Run `openspec validate "architecture-patterns-tutorial" --json` and verify the change passes.
