# Design Patterns & Architecture Study

Original study notes and runnable examples for all 23 GoF patterns in Elixir, Dart, Go, and Rust, plus architecture tutorials, engineering principles, and capstone practice.

> Inspiration: refactoring.guru catalog and GeeksforGeeks catalog (coverage only — all prose, diagrams, and code here are original). See [CONTRIBUTING](guides/CONTRIBUTING.md).

> Single source of truth: all study content lives under `content/` — see [content/MAPPING.md](content/MAPPING.md) for the symlink map (`patterns/`, `architecture/`, `principles/`, `practice/` at root and under `docs/` are views onto `content/`).

## How to use this repository

Read the suggested study order below, or start from a concrete problem in the [canonical selection guide](guides/selection.md#1-patterns). Study the pattern or architecture lesson before applying it in a [capstone](practice/README.md). Each lesson states its assumptions, trade-offs, failure behavior, and what to avoid; diagrams have captions and adjacent prose. Follow runnable examples for code, then check your understanding with exercises, self-checks, or capstone rubrics. Contributors should follow the [explanation, diagram, and verification standards](guides/CONTRIBUTING.md).

## 1. Design Patterns

Per-pattern study pages grouped by category, plus a unified [selection guide](guides/selection.md#1-patterns).

- Creational (5): [Factory Method](patterns/creational/factory-method.md) · [Abstract Factory](patterns/creational/abstract-factory.md) · [Builder](patterns/creational/builder.md) · [Prototype](patterns/creational/prototype.md) · [Singleton](patterns/creational/singleton.md) — overview: [Creational](patterns/creational/README.md)
- Structural (7): [Adapter](patterns/structural/adapter.md) · [Bridge](patterns/structural/bridge.md) · [Composite](patterns/structural/composite.md) · [Decorator](patterns/structural/decorator.md) · [Facade](patterns/structural/facade.md) · [Flyweight](patterns/structural/flyweight.md) · [Proxy](patterns/structural/proxy.md) — overview: [Structural](patterns/structural/README.md)
- Behavioral (11): [Chain of Responsibility](patterns/behavioral/chain-of-responsibility.md) · [Command](patterns/behavioral/command.md) · [Interpreter](patterns/behavioral/interpreter.md) · [Iterator](patterns/behavioral/iterator.md) · [Mediator](patterns/behavioral/mediator.md) · [Memento](patterns/behavioral/memento.md) · [Observer](patterns/behavioral/observer.md) · [State](patterns/behavioral/state.md) · [Strategy](patterns/behavioral/strategy.md) · [Template Method](patterns/behavioral/template-method.md) · [Visitor](patterns/behavioral/visitor.md) — overview: [Behavioral](patterns/behavioral/README.md)
- Each pattern page now includes its complex scenario, edge cases, and expanded anti-pattern guidance (merged from the former depth pages).

## 2. Architecture (Application / System)

Two tracks: how code is structured inside one project vs how services communicate at scale. Overview and decision guidance: [architecture tutorial](architecture/README.md) and [selection guide §2](guides/selection.md#2-architecture).

- Application (6): [Layered](architecture/application/layered.md) · [Hexagonal](architecture/application/hexagonal.md) · [Onion](architecture/application/onion.md) · [Clean](architecture/application/clean.md) · [Vertical Slice](architecture/application/vertical-slice.md) · [MVC / MVVM / MVP](architecture/application/mvc-mvvm-mvp.md)
- System (7): [Monolithic](architecture/system/monolithic.md) · [Modular Monolith](architecture/system/modular-monolith.md) · [Microservices](architecture/system/microservices.md) · [Event-Driven](architecture/system/event-driven.md) · [Serverless](architecture/system/serverless.md) · [SOA](architecture/system/soa.md) · [CQRS & Event Sourcing](architecture/system/cqrs-event-sourcing.md)
- Each architecture page now includes its complex scenario, edge cases, and expanded failure-mode guidance (merged from the former depth pages).

## 3. Principles

Study catalog of 110 principles across 11 categories — see [principles index](principles/README.md) and [selection guide §3](guides/selection.md#3-principles).

- [SOLID](principles/solid.md) (1–5) · [General Design](principles/general-design.md) (6–20) · [Architecture](principles/architecture.md) (21–33) · [Distributed Systems](principles/distributed-systems.md) (34–52) · [Performance](principles/performance.md) (53–61) · [Security](principles/security.md) (62–69) · [Testing](principles/testing.md) (70–77) · [API](principles/api.md) (78–84) · [Development](principles/development.md) (85–92) · [Functional](principles/functional.md) (93–100) · [BEAM/OTP](principles/beam-otp.md) (101–110)

## 4. Practice

Capstone exercises combining patterns and architecture — see [practice index](practice/README.md).

- [Resilient E-Commerce Order Pipeline](practice/order-pipeline.md) · [Concurrent Multi-Format Report Generator](practice/report-generator.md) · [Moderated Multi-Room Chat Router](practice/chat-router.md) · [Extraction-Ready Modular Monolith](practice/modular-monolith-orders.md) · [Replayable Event-Driven Payments](practice/event-driven-payments.md) · [Isolated Multi-Tenant SaaS](practice/multi-tenant-saas.md)

## 5. Guides

- [Selection guide](guides/selection.md) — patterns, architecture, principles, and practice routed from a concrete constraint, with confused-pair and trade-off tables
- [Contributing](guides/CONTRIBUTING.md) — originality rules, explanation and Mermaid standards, and review checklist
- [GitHub Pages](guides/github-pages.md) — local preview, full documentation checks, generated-gallery checks, and deploy

## 6. Examples

- [Example gallery](examples/gallery.md) — rendered source and output for every pattern example; generated by `make gallery`, never hand-edited

## Suggested study order

1. Strategy, Observer, Factory Method — core vocabulary.
2. Decorator, Adapter, Facade, Command, State.
3. Builder, Abstract Factory, Composite, Iterator, Template Method.
4. Layered, Monolithic — the baseline everything else reacts to.
5. Vertical Slice, Modular Monolith — first escapes from pure layering.
6. Hexagonal, Onion, Clean — ports, rings, and dependency rules as a group.
7. Singleton, Bridge, Proxy, Chain of Responsibility, Mediator.
8. Microservices, Event-Driven — distribution and async as a group.
9. Prototype, Flyweight, Memento, Interpreter, Visitor.
10. SOA, Serverless, CQRS & Event Sourcing — enterprise, functions, and data separation last.

## Running examples

Quick ways (from repo root):

```sh
./run.sh elixir strategy          # or dart / go / rust
./run.sh all                      # run all 92 examples
make run LANG=elixir PATTERN=strategy
make run-all
```

Or manually:

- Elixir: `cd examples/elixir/strategy && elixir main.exs`
- Dart: `cd examples/dart/strategy && dart main.dart`
- Go: `cd examples/go/strategy && go run main.go`
- Rust: `cd examples/rust/strategy && cargo run --quiet`

Each pattern folder has the same scenario in all four languages. Generated `target/`, `.dart_tool/`, and similar build outputs are not source content.

## Documentation checks

From the repository root, run `make docs-check` to validate canonical inventory, links and anchors, mdBook output, and browser-rendered Mermaid. Run `make gallery-check` for generated-gallery freshness and `run.sh all` for all 92 examples. Setup and development-only browser prerequisites are in [GitHub Pages](guides/github-pages.md#documentation-checks).
