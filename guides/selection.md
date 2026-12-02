# Selection Guide

> Part of the unified study index: [Home](../index.md). Canonical chooser for patterns, architecture, principles, and capstone practice. Category overviews link here instead of keeping competing tables.

Start from the constraint that is actually causing pain, then narrow to 2–3 candidates. Read each candidate's avoid conditions before choosing; a matching keyword alone is not a design justification.

1. Name the observable problem and its constraint: variant behavior, dependency direction, deployment independence, latency, consistency, audit, or team ownership.
2. Use the relevant router to find candidates and compare **who owns the decision** and **what complexity each candidate adds**.
3. Follow the canonical lesson, then apply the corresponding capstone when you need to test several choices together.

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

#### More commonly confused patterns

- [Decorator](../patterns/structural/decorator.md) adds behavior to one wrapped contract; [Proxy](../patterns/structural/proxy.md) controls access to one represented object; [Adapter](../patterns/structural/adapter.md) translates an incompatible contract.
- [Composite](../patterns/structural/composite.md) forms a part-whole tree; Decorator adds responsibilities around one object.
- [Command](../patterns/behavioral/command.md) represents an action, execution context, or compensation; [Memento](../patterns/behavioral/memento.md) captures restorable state. Command logs can use mementos but do not replace them.
- [Chain of Responsibility](../patterns/behavioral/chain-of-responsibility.md) passes a request through handlers; [Mediator](../patterns/behavioral/mediator.md) coordinates a known network of colleagues.
- [Observer](../patterns/behavioral/observer.md) broadcasts changes to independent subscribers; Mediator controls interactions among known roles.
- [Iterator](../patterns/behavioral/iterator.md) controls traversal; [Visitor](../patterns/behavioral/visitor.md) controls the operation applied during traversal.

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

**How to read this decision view:** choose the application structure and deployment unit first, then add communication or read/write patterns only for a separate measured need. The end nodes are starting candidates, not mandatory stacks.

```mermaid
flowchart TD
  Start["What constraint drives the change?"] --> Deploy{"Must this capability deploy<br/>or scale independently?"}
  Deploy -->|Yes: teams or scaling differ| Micro["Candidate: Microservices<br/>accept service/data operations"]
  Deploy -->|No: one deployment is acceptable| Code{"What must change independently<br/>inside the codebase?"}
  Code -->|Technical layers are stable| Layer["Candidate: Layered + Monolithic<br/>keep the simple baseline"]
  Code -->|Features evolve separately| Slice["Candidate: Vertical Slice<br/>+ Modular Monolith"]
  Code -->|Infrastructure must be replaceable| Ports["Candidate: Hexagonal<br/>or Onion/Clean for domain rules"]
  Micro --> Async{"May reactions complete later<br/>with duplicate-safe consumers?"}
  Layer --> Async
  Slice --> Async
  Ports --> Async
  Async -->|Yes: fan-out or burst buffering| Events["Add: Event-Driven<br/>broker, outbox, idempotency"]
  Async -->|No: immediate answer required| Direct["Keep: synchronous transactional path"]
  Events --> Reads{"Do write invariants and read shapes<br/>need separate models or replay?"}
  Direct --> Reads
  Reads -->|Yes: measured need| CQRS["Add: CQRS; add Event Sourcing<br/>when authoritative history is required"]
  Reads -->|No: simple CRUD| Stop["Stop adding architecture<br/>verify the simplest path meets the constraint"]
```

### Confused pairs (summary — full tables in the tutorial)

- Hexagonal vs Onion vs Clean: ports/adapters vs domain-centered rings vs entities+use-cases rings. Choose Hexagonal when swapping infrastructure matters most; Onion/Clean when domain purity or rule enforcement matters most.
- Layered vs Vertical Slice: technical layers vs feature slices. Choose Vertical Slice when features evolve independently.
- Modular Monolith vs Microservices: one deployable with enforced module boundaries vs many independently deployable services. Choose the monolith first; extract when scaling or deploy independence outweighs ops cost.
- Event-Driven vs CQRS & Event Sourcing: broker-decoupled reactions vs read/write separation with an immutable event log. Choose the latter when reads and writes scale differently or audit/replay matters. CQRS does not require Event Sourcing, and Event Sourcing does not require CQRS.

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

### Resolve principle tensions

| Tension | Decision question |
|---|---|
| [DRY](../principles/general-design.md#6-dry-dont-repeat-yourself) versus [KISS](../principles/general-design.md#7-kiss-keep-it-simple-stupid) / [YAGNI](../principles/general-design.md#8-yagni-you-arent-gonna-need-it) | Is duplicated knowledge stable and already varying together, or would an abstraction merely predict a future need? |
| [Explicit over Implicit](../principles/general-design.md#19-explicit-over-implicit) versus [Convention over Configuration](../principles/general-design.md#20-convention-over-configuration) | Does a convention remove a recurring safe decision, or hide behavior reviewers must see? |
| [Strong Consistency](../principles/distributed-systems.md#37-strong-consistency) versus [Eventual Consistency](../principles/distributed-systems.md#36-eventual-consistency) | What incorrect outcome can stale data cause, and what latency/availability budget can pay to prevent it? |
| [Retry with Backoff](../principles/distributed-systems.md#42-retry-with-backoff) versus [Circuit Breaker](../principles/distributed-systems.md#40-circuit-breaker-pattern) | Is this a bounded transient retry, or sustained failure that should stop calls and probe recovery? |
| [Fail Fast](../principles/general-design.md#16-fail-fast-principle) versus [Fail Securely](../principles/security.md#66-fail-securely) | Can the caller see the failure, and must the error path deny access or hide sensitive detail? |
| [Premature Optimization](../principles/performance.md#53-premature-optimization-principle) versus [Data-Oriented Design](../principles/performance.md#60-data-oriented-design) | Is there a measured hotspot and representative workload, or is layout complexity added without evidence? |
| [Small Batch](../principles/development.md#87-small-batch-principle) versus [Defensive Programming](../principles/general-design.md#17-defensive-programming) | Which checks protect real boundaries, and which speculative branches make a small change harder to verify? |

## 4. Practice

Choose a capstone by the combination you need to rehearse, not by its domain name. Read the constraints first, predict the workflow and failure behavior, then compare your design with the solution sketch and objective rubric.

| Design problem to rehearse | Start here | Required combination and evidence |
|---|---|---|
| Add payment methods and refunds without unsafe retries | [Resilient E-Commerce Order Pipeline](../practice/order-pipeline.md) | Builder + Strategy + Command + Observer; valid orders, one retry owner, committed notifications, compensating audit |
| Coordinate cached reports under concurrent requests | [Concurrent Multi-Format Report Generator](../practice/report-generator.md) | Strategy + Template Method + Proxy + Observer; cache hit/miss, single-flight work, immutable snapshots |
| Route chat while preserving moderation and version semantics | [Moderated Multi-Room Chat Router](../practice/chat-router.md) | Mediator + Chain of Responsibility + Command + Memento; screening decisions, ordered hide/restore, isolated rooms |
| Enforce module boundaries now and extract later | [Extraction-Ready Modular Monolith](../practice/modular-monolith-orders.md) | Modular Monolith + Hexagonal + Strategy + Domain Events; allowed calls, owned data, measured extraction |
| Recover payments from duplicates and rebuild audit views | [Replayable Event-Driven Payments](../practice/event-driven-payments.md) | Microservices + Event-Driven + CQRS/Event Sourcing; outbox, idempotent consumers, projection lag, side-effect-free replay |
| Isolate tenants across routing, data, regions, and quotas | [Isolated Multi-Tenant SaaS](../practice/multi-tenant-saas.md) | Microservices + Event-Driven + Bulkheads + Zero Trust; verified tenant context, regional ownership, bounded load |

For a first capstone, start with **Order Pipeline** for object-level collaboration or **Event-Driven Payments** for service and data-flow reasoning. Choose **Modular Monolith Orders** before **Microservices** if independent deployment is only a hypothetical need.
