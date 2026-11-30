# Architecture Patterns Tutorial

> Part of the unified study index: [Home](../../index.md) · canonical decision guidance in [selection guide](../../guides/selection.md#2-architecture).

Two tracks: how code is structured inside one project vs how services and infrastructure communicate at scale. All pages are original prose with text-native Mermaid diagrams and illustrative pseudocode.

## Application Architecture (Code Structure)

- [Layered](application/layered.md) — horizontal layers, each talks only to the layer below.
- [Hexagonal](application/hexagonal.md) — core logic isolated behind ports, adapters face the outside.
- [Onion](application/onion.md) — domain model at the center, inward-pointing dependencies.
- [Clean](application/clean.md) — concentric rings around Entities and Use Cases, strict dependency rule.
- [Vertical Slice](application/vertical-slice.md) — organize by feature slice, not technical layers.
- [MVC / MVVM / MVP](application/mvc-mvvm-mvp.md) — UI separations compared in one table.
- Depth: [layered](application/depth/layered.md) · [hexagonal](application/depth/hexagonal.md) · [onion](application/depth/onion.md) · [clean](application/depth/clean.md) · [vertical-slice](application/depth/vertical-slice.md) · [mvc-mvvm-mvp](application/depth/mvc-mvvm-mvp.md)

## System & Distributed Architecture (Infrastructure & Scale)

- [Monolithic](system/monolithic.md) — one codebase, one deployable unit.
- [Modular Monolith](system/modular-monolith.md) — one deployable, strict module boundaries inside.
- [Microservices](system/microservices.md) — small independently deployable services, each owning its data.
- [Event-Driven](system/event-driven.md) — async events via a broker decouple producers from consumers.
- [Serverless](system/serverless.md) — ephemeral functions and managed backends, no servers to run.
- [SOA](system/soa.md) — larger reusable enterprise services, often coordinated via an ESB.
- [CQRS & Event Sourcing](system/cqrs-event-sourcing.md) — separate read/write models, every change stored as an event.
- Depth: [monolithic](system/depth/monolithic.md) · [modular-monolith](system/depth/modular-monolith.md) · [microservices](system/depth/microservices.md) · [event-driven](system/depth/event-driven.md) · [serverless](system/depth/serverless.md) · [soa](system/depth/soa.md) · [cqrs-event-sourcing](system/depth/cqrs-event-sourcing.md)

## Suggested Study Order

1. Layered, Monolithic — the baseline everything else reacts to.
2. Vertical Slice, Modular Monolith — first escapes from pure layering.
3. Hexagonal, Onion, Clean — ports, rings, and dependency rules as a group.
4. MVC / MVVM / MVP — UI separations after core structure clicks.
5. Microservices, Event-Driven — distribution and async as a group.
6. SOA, Serverless, CQRS & Event Sourcing — enterprise, functions, and data separation last.

## Comparisons

### Hexagonal vs Onion vs Clean

| Question | Hexagonal | Onion | Clean |
|---|---|---|---|
| Center | Application core | Domain model | Entities + Use Cases |
| Mechanism | Ports (interfaces) + adapters | Concentric rings, inward deps | Rings + strict dependency rule |
| Choose when | Swapping UI/DB/API matters most | Domain purity with infra outside | Enforcing layered rules at scale |

### Layered vs Vertical Slice

| Question | Layered | Vertical Slice |
|---|---|---|
| Organized by | Technical layer | Feature |
| Change shape | Cross-layer for one feature | One folder per feature |
| Choose when | Small team, uniform stack | Features evolve independently |

### Modular Monolith vs Microservices

| Question | Modular Monolith | Microservices |
|---|---|---|
| Deployables | One | Many |
| Boundaries | In-code modules, enforced | Service + database per capability |
| Choose when | One team, need boundaries first | Independent scaling and deploys outweigh ops cost |

### Event-Driven vs CQRS & Event Sourcing

| Question | Event-Driven | CQRS & Event Sourcing |
|---|---|---|
| Center | Events triggering decoupled services | Read/write separation + immutable event log |
| Transport | Broker delivery | Event log as source of truth |
| Choose when | Reacting across services | Reads and writes scale or evolve differently |

## Decision Guide

- Solo project, simple CRUD → Layered + Monolithic.
- Growing team, one deployable → Vertical Slice + Modular Monolith.
- Swappable UI/DB/providers → Hexagonal (or Onion/Clean if domain-centric).
- UI-heavy client → MVC / MVVM / MVP per platform norms.
- Independent scaling per capability → Microservices; add Event-Driven for async flows.
- Enterprise reuse across business units → SOA with ESB governance.
- Spiky workloads, minimal ops → Serverless functions + managed backends.
- Read-heavy with complex writes → CQRS; add Event Sourcing when audit/replay matters.

Combinations are normal: e.g., Clean inside a Modular Monolith module, or Vertical Slices each exposing ports, or Microservices communicating via events with CQRS on the hot path.
