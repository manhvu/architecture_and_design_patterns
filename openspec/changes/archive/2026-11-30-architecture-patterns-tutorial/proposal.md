# Proposal

## Why

Learners confuse code-structure choices with infrastructure choices. A single tutorial separating application architecture from system architecture gives architects a clear map from the 13 patterns the user listed to concrete trade-offs.

## What Changes

- Create a new top-level tutorial area `architecture/` (separate from `patterns/` and `examples/`) with 13 original pages: 6 application patterns and 7 system/distributed patterns from the request.
- Application track: Layered (N-Tier), Hexagonal (Ports & Adapters), Onion, Clean, Vertical Slice, MVC / MVVM / MVP — each with structure, dependency rules, and a small illustrative snippet.
- System track: Monolithic, Modular Monolith, Microservices, Event-Driven (Kafka/RabbitMQ-style), Serverless (FaaS), SOA (ESB-style), CQRS & Event Sourcing — each with topology, communication model, scaling and operational trade-offs.
- Mixed-tutorial format per user choice: prose plus Mermaid diagrams and language-agnostic pseudocode/config sketches only; no runnable multi-language setup.
- Add `architecture/README.md` index with two-track map, comparison tables, and a decision guide (team size, complexity, scaling, ops cost).

## Capabilities

### New Capabilities

- `application-architecture`: Tutorial pages and rules for the 6 code-structure patterns — layering, dependency direction, ports/adapters, slices, and UI separations with illustrative snippets.
- `system-architecture`: Tutorial pages for the 7 distributed patterns — deployment units, service communication, async events, functions, ESB coordination, and read/write separation with topology guidance.
- `architecture-navigation`: Tutorial index, cross-track comparisons, and decision guidance helping architects choose and combine patterns.

### Modified Capabilities

None — `openspec/specs/` is empty; prior design-pattern resource is unarchived change content, not a main spec.

## Impact

- New files only under `architecture/` plus root README link; no changes to `patterns/`, `examples/`, or `guides/`.
- No runtime dependencies; diagrams are Mermaid text, snippets are pseudocode.
