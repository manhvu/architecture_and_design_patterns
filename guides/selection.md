# Selection Guide

> Part of the unified study index: [Home](../index.md). Canonical chooser for all three pillars — patterns, architecture, and principles. Category overviews link here instead of keeping competing tables.

Start from your problem, then narrow to 2-3 candidates.

## 1. Patterns

### By problem type

- Need to create objects without naming exact classes?
  - One product kind varies → [Factory Method](../patterns/creational/factory-method.md)
  - Whole family must match → [Abstract Factory](../patterns/creational/abstract-factory.md)
  - Complex object built in steps → [Builder](../patterns/creational/builder.md)
  - Many similar copies → [Prototype](../patterns/creational/prototype.md)
  - Exactly one shared owner → [Singleton](../patterns/creational/singleton.md)

- Need to fit pieces together?
  - Incompatible interfaces → [Adapter](../patterns/structural/adapter.md)
  - Abstraction vs implementation vary separately → [Bridge](../patterns/structural/bridge.md)
  - Tree of wholes and parts → [Composite](../patterns/structural/composite.md)
  - Add responsibilities at runtime → [Decorator](../patterns/structural/decorator.md)
  - Simplify a subsystem → [Facade](../patterns/structural/facade.md)
  - Many similar small objects → [Flyweight](../patterns/structural/flyweight.md)
  - Control access or defer cost → [Proxy](../patterns/structural/proxy.md)

- Need to organize behavior?
  - Pass request along a chain → [Chain of Responsibility](../patterns/behavioral/chain-of-responsibility.md)
  - Turn requests into objects with undo → [Command](../patterns/behavioral/command.md)
  - Tiny language to evaluate → [Interpreter](../patterns/behavioral/interpreter.md)
  - Walk a collection without exposing it → [Iterator](../patterns/behavioral/iterator.md)
  - Route chat between peers → [Mediator](../patterns/behavioral/mediator.md)
  - Snapshot and restore → [Memento](../patterns/behavioral/memento.md)
  - Broadcast change to followers → [Observer](../patterns/behavioral/observer.md)
  - Behavior follows internal status → [State](../patterns/behavioral/state.md)
  - Swap one swappable step → [Strategy](../patterns/behavioral/strategy.md)
  - Fixed skeleton, varying steps → [Template Method](../patterns/behavioral/template-method.md)
  - Add operations over a structure → [Visitor](../patterns/behavioral/visitor.md)

### Confused pairs

#### Factory Method vs Abstract Factory vs Builder

| Question | Answer |
|---|---|
| How many kinds per call? | Factory Method: one. Abstract Factory: a family. Builder: one complex object over steps. |
| When to choose Factory Method? | One flow, product kind varies. |
| When to choose Abstract Factory? | Parts must match (theme, platform). |
| When to choose Builder? | Assembly needs order + validation. |

#### Adapter vs Facade vs Proxy

| Question | Answer |
|---|---|
| What problem? | Adapter: wrong interface. Facade: too complex. Proxy: control access. |
| When Adapter? | Wrap one existing type to fit a new contract. |
| When Facade? | One simple call drives many subsystem calls. |
| When Proxy? | Same interface, but lazy, cached, or guarded. |

#### Strategy vs State vs Template Method

| Question | Answer |
|---|---|
| Who picks the variant? | Strategy: caller injects. State: object transitions itself. Template Method: subclass fills a step. |
| When Strategy? | Runtime choice among peer algorithms. |
| When State? | Behavior must track status lifecycle. |
| When Template Method? | Skeleton fixed, one step varies by subclass. |

## 2. Architecture

Canonical decision guidance for the [architecture tutorial](../architecture/README.md). The tutorial keeps the full comparison tables; this section is the quick router.

### By situation

- Solo project, simple CRUD → [Layered](../architecture/application/layered.md) + [Monolithic](../architecture/system/monolithic.md).
- Growing team, one deployable → [Vertical Slice](../architecture/application/vertical-slice.md) + [Modular Monolith](../architecture/system/modular-monolith.md).
- Swappable UI/DB/providers → [Hexagonal](../architecture/application/hexagonal.md) (or [Onion](../architecture/application/onion.md)/[Clean](../architecture/application/clean.md) if domain-centric).
- UI-heavy client → [MVC / MVVM / MVP](../architecture/application/mvc-mvvm-mvp.md) per platform norms.
- Independent scaling per capability → [Microservices](../architecture/system/microservices.md); add [Event-Driven](../architecture/system/event-driven.md) for async flows.
- Enterprise reuse across business units → [SOA](../architecture/system/soa.md) with ESB governance.
- Spiky workloads, minimal ops → [Serverless](../architecture/system/serverless.md) functions + managed backends.
- Read-heavy with complex writes → [CQRS & Event Sourcing](../architecture/system/cqrs-event-sourcing.md); add Event Sourcing when audit/replay matters.

Combinations are normal: e.g., Clean inside a Modular Monolith module, or Vertical Slices each exposing ports, or Microservices communicating via events with CQRS on the hot path.

### Confused pairs (summary — full tables in the tutorial)

- Hexagonal vs Onion vs Clean: ports/adapters vs domain-centered rings vs entities+use-cases rings. Choose Hexagonal when swapping infrastructure matters most; Onion/Clean when domain purity or rule enforcement matters most.
- Layered vs Vertical Slice: technical layers vs feature slices. Choose Vertical Slice when features evolve independently.
- Modular Monolith vs Microservices: one deployable with enforced module boundaries vs many independently deployable services. Choose the monolith first; extract when scaling or deploy independence outweighs ops cost.
- Event-Driven vs CQRS & Event Sourcing: broker-decoupled reactions vs read/write separation with an immutable event log. Choose the latter when reads and writes scale differently or audit/replay matters.

## 3. Principles

How to use the [110-principle catalog](../principles/README.md) without reading it cover to cover.

### By problem type

- Designing a class or module? Start with [SOLID](../principles/solid.md) (1–5) and [General Design](../principles/general-design.md) (6–20): SRP, OCP, DRY, Composition over Inheritance, Program to an Interface.
- Structuring the codebase? See [Architecture](../principles/architecture.md) (21–33): Dependency Rule, Modularity, Bounded Context.
- Going distributed? See [Distributed Systems](../principles/distributed-systems.md) (34–52): CAP, Idempotency, Retry with Backoff, Circuit Breaker — pair with [Event-Driven](../architecture/system/event-driven.md) and [Microservices](../architecture/system/microservices.md).
- Worried about speed or resources? See [Performance](../principles/performance.md) (53–61): Premature Optimization, Bounded Resource, Batch Processing.
- Handling auth, input, or secrets? See [Security](../principles/security.md) (62–69): Zero Trust, Least Privilege, Fail Securely.
- Writing tests? See [Testing](../principles/testing.md) (70–77): Test Pyramid, FIRST, Test Isolation.
- Designing an API or message format? See [API](../principles/api.md) (78–84): Postel's Law, Backward Compatibility, SemVer.
- Improving delivery? See [Development](../principles/development.md) (85–92): Small Batch, Automation First, SSOT.
- Working functionally or on the BEAM? See [Functional](../principles/functional.md) (93–100) and [BEAM/OTP](../principles/beam-otp.md) (101–110): Immutability, Let It Crash, Supervision Trees.

### How to apply

1. Read the principle's **Rationale** before applying it; principles trade off against each other (e.g. DRY vs KISS, Strong vs Eventual Consistency).
2. Check the **Anti-pattern** note to recognize misuse.
3. Follow **Related** links to neighboring principles and canonical pattern/architecture pages.
4. When a principle summarizes an architecture pattern (Hexagonal, Clean, Onion, CQRS, Event Sourcing), follow its link to the canonical `architecture/` page for the full treatment.
