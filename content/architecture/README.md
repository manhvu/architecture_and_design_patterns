# Architecture Patterns Tutorial

> Part of the unified study index: [Home](../../index.md) · canonical decision guidance in [selection guide](../../guides/selection.md#2-architecture).

Architecture here has two independent tracks: **how code depends on other code inside an application** and **how deployable units communicate and own data**. Choosing Microservices does not choose Clean Architecture, and choosing Hexagonal does not require a distributed system. Keep those decisions separate before combining them.

## Before you start

Know what a module boundary, interface, transaction, and deployable unit are. For every lesson, ask four questions:

1. Which dependency or scaling constraint is driving the change?
2. Which boundary owns the decision and its data?
3. What happens on one concrete request when that boundary fails?
4. Which simpler architecture satisfies the current team and workload?

**How to read this router:** answer the application and system questions independently. Communication and read/write patterns are additions for specific constraints, not mandatory destinations.

```mermaid
flowchart TD
  Start["Name the constraint before the pattern"] --> App["Application track<br/>Where may code dependencies point?"]
  Start --> Sys["System track<br/>What deploys, scales, and owns data?"]
  App --> AppChoice{"What must change independently?"}
  AppChoice -->|Technical layers| Layered["Layered"]
  AppChoice -->|Features| Slice["Vertical Slice"]
  AppChoice -->|Infrastructure behind contracts| Ports["Hexagonal / Onion / Clean"]
  AppChoice -->|UI roles and updates| UI["MVC / MVVM / MVP"]
  Sys --> Deploy{"Is one deployable sufficient?"}
  Deploy -->|Yes with weak boundaries| Mono["Monolithic"]
  Deploy -->|Yes with enforced modules| ModMono["Modular Monolith"]
  Deploy -->|No: independent release or scale| Micro["Microservices"]
  Micro --> Comm{"Must reactions wait for the caller?"}
  Mono --> Comm
  ModMono --> Comm
  Comm -->|No: buffered async is acceptable| Events["Add Event-Driven"]
  Comm -->|Yes: authoritative immediate answer| Direct["Keep synchronous transactional path"]
  Events --> Models{"Do writes and reads need separate models<br/>or authoritative replay?"}
  Direct --> Models
  Models -->|Yes: measured need| CQRS["Add CQRS; add Event Sourcing<br/>only when the event log is authoritative"]
  Models -->|No| Simple["Keep one model and the simplest sufficient architecture"]
```

## Application Architecture (Code Structure)

Study these pages when dependency direction, feature ownership, testability, or UI update responsibilities are the main problem.

- [Layered](application/layered.md) — technical layers with explicit allowed call direction.
- [Hexagonal](application/hexagonal.md) — application behavior behind ports, with external mechanisms in adapters.
- [Onion](application/onion.md) — domain model at the center and dependencies pointing inward.
- [Clean](application/clean.md) — Entities and Use Cases protected by a strict dependency rule.
- [Vertical Slice](application/vertical-slice.md) — feature-oriented ownership instead of shared technical-layer folders.
- [MVC / MVVM / MVP](application/mvc-mvvm-mvp.md) — UI roles and update flows compared by platform and testability needs.

Each application page includes topology, a concrete request or UI flow, complex edge cases, and failure guidance.

## System & Distributed Architecture (Deployment, Communication & Data)

Study these pages when deployment independence, scaling, service ownership, latency, consistency, or operations are the main problem.

- [Monolithic](system/monolithic.md) — one deployable unit with the simplest operational baseline.
- [Modular Monolith](system/modular-monolith.md) — one deployable with enforced module and data boundaries.
- [Microservices](system/microservices.md) — independently deployable services with explicit data ownership and failure behavior.
- [Event-Driven](system/event-driven.md) — broker-delivered facts decouple producers from asynchronous consumers.
- [Serverless](system/serverless.md) — ephemeral functions and managed backends shift infrastructure responsibility to a provider.
- [SOA](system/soa.md) — reusable enterprise services with shared governance and often mediated communication.
- [CQRS & Event Sourcing](system/cqrs-event-sourcing.md) — separate read/write models; optionally use an authoritative event log for history and replay.

Each system page includes deployment/data topology, a timed scaling or failure walkthrough, and constraint-based alternatives.

## Suggested Study Order

1. [Layered](application/layered.md) + [Monolithic](system/monolithic.md) — establish the baseline everything else reacts to.
2. [Vertical Slice](application/vertical-slice.md) + [Modular Monolith](system/modular-monolith.md) — introduce feature and module boundaries without distribution.
3. [Hexagonal](application/hexagonal.md), [Onion](application/onion.md), [Clean](application/clean.md) — compare ports, rings, and dependency rules.
4. [MVC / MVVM / MVP](application/mvc-mvvm-mvp.md) — apply role separation to UI behavior.
5. [Microservices](system/microservices.md) + [Event-Driven](system/event-driven.md) — make independent deployment, asynchronous delivery, duplicates, and recovery explicit.
6. [SOA](system/soa.md), [Serverless](system/serverless.md), [CQRS & Event Sourcing](system/cqrs-event-sourcing.md) — evaluate enterprise governance, managed execution, and read/write separation last.

## Comparisons

### Hexagonal vs Onion vs Clean

| Question | Hexagonal | Onion | Clean |
|---|---|---|---|
| Center | Application core | Domain model | Entities + Use Cases |
| Mechanism | Ports (interfaces) + adapters | Concentric rings, inward dependencies | Rings + strict dependency rule |
| Choose when | Replacing UI, DB, or providers behind stable contracts is the main constraint | Domain purity and application services should remain independent of infrastructure | Entities/use-case boundaries need explicit enforcement across a larger codebase |

### Layered vs Vertical Slice

| Question | Layered | Vertical Slice |
|---|---|---|
| Organized by | Technical responsibility | Feature or user capability |
| Change shape | One feature may cross several shared layers | Most feature changes stay inside one slice |
| Choose when | A small, uniform codebase benefits from shared technical conventions | Features evolve independently and cross-layer shared code causes contention |

### Modular Monolith vs Microservices

| Question | Modular Monolith | Microservices |
|---|---|---|
| Deployables | One | Many |
| Boundaries | In-process modules with enforced contracts and data ownership | Service and database ownership per capability |
| Choose when | Boundaries are needed but independent release/scale is not | Independent scaling, release, or isolation outweighs network and operational cost |

### Event-Driven vs CQRS & Event Sourcing

| Question | Event-Driven | CQRS & Event Sourcing |
|---|---|---|
| Primary problem | Reactions must be temporally decoupled from a producer | Write invariants and query shapes need different models; history may need replay |
| Mechanism | Broker delivery to independent consumers | Separate write/read models; optional authoritative append-only event log |
| Choose when | Fan-out, bursts, or delayed reactions justify broker operations | Measured read/write divergence or audit/replay needs justify projections and log governance |

## Decision Guide

- Solo project or simple CRUD → start with Layered + Monolithic and measure actual pressure before adding boundaries.
- Growing feature contention in one deployable → compare Vertical Slice + Modular Monolith before considering service extraction.
- Replaceable UI, database, or providers → compare Hexagonal with Onion/Clean based on how much domain-rule enforcement is needed.
- UI-heavy client → select MVC, MVVM, or MVP according to platform conventions, update flow, and testability.
- Independent release or scaling is a demonstrated requirement → consider Microservices; add Event-Driven only for workflows that tolerate asynchronous, duplicate-safe reactions.
- Enterprise reuse across business units with shared governance → evaluate SOA and its mediation/operational cost rather than assuming an ESB is mandatory.
- Spiky event-driven workloads with limited infrastructure capacity → evaluate Serverless concurrency, cold-start, and provider constraints.
- Read/write models have demonstrably different scaling or query needs → consider CQRS; add Event Sourcing only when an authoritative replayable history is also required.

Use the [canonical architecture router](../../guides/selection.md#2-architecture) for a quick choice, then read the candidate lesson's failure walkthrough and avoid conditions. Combinations are valid only when each addresses a separate constraint—for example Clean inside a Modular Monolith module, or Microservices using Event-Driven delivery with CQRS on one measured hot path.
