# Capstone Practice

> Part of the unified study index: [Home](../../index.md) · choose by design problem in the [practice router](../../guides/selection.md#4-practice).

Six multi-pattern exercises combine design and architecture patterns under realistic delivery constraints. Each capstone includes a scenario brief, constraints, required-pattern rationale, an end-to-end workflow with a worked outcome, an illustrative non-runnable sketch, and an observable review rubric.

## How to practice

1. **Read the brief and constraints first.** Identify the latency, consistency, security, ownership, and team limits before looking at the required patterns.
2. **Predict the workflow.** Draw who calls whom, where state commits, and which component owns retry or recovery. Note where you would use a simpler alternative.
3. **Compare with the required patterns and workflow.** Trace one concrete input through the normal and failure paths. Every required pattern should own a visible responsibility rather than appear as a label.
4. **Use the rubric as evidence, not a checklist of intentions.** Mark each criterion pass only when your design shows the stated observable behavior; otherwise revise the workflow or pseudocode.
5. **Change one constraint and repeat.** For example, remove the broker, halve the latency budget, or double concurrency. A good design explanation identifies which choice changes and which boundary remains stable.

## Suggested entry paths

- **Object-level collaboration:** start with Order Pipeline after [Builder](../patterns/creational/builder.md), [Strategy](../patterns/behavioral/strategy.md), [Command](../patterns/behavioral/command.md), and [Observer](../patterns/behavioral/observer.md).
- **Concurrency and traversal:** choose Report Generator or Chat Router after [Template Method](../patterns/behavioral/template-method.md), [Mediator](../patterns/behavioral/mediator.md), and [Memento](../patterns/behavioral/memento.md).
- **Boundaries without distribution:** start with Modular Monolith Orders after [Layered](../architecture/application/layered.md), [Hexagonal](../architecture/application/hexagonal.md), and [Modular Monolith](../architecture/system/modular-monolith.md).
- **Distributed recovery:** choose Event-Driven Payments after [Microservices](../architecture/system/microservices.md), [Event-Driven](../architecture/system/event-driven.md), and [Idempotency](../principles/distributed-systems.md#38-idempotency-principle).
- **Mixed application and system constraints:** choose Multi-Tenant SaaS after [Vertical Slice](../architecture/application/vertical-slice.md), [Bulkhead](../principles/distributed-systems.md#39-bulkhead-principle), and [Zero Trust](../principles/security.md#62-zero-trust-principle).

## Design-only

- [Resilient E-Commerce Order Pipeline](order-pipeline.md) — Builder, Strategy, Command, and Observer separate valid order assembly, payment variants, refunds, retry ownership, and committed notifications.
- [Concurrent Multi-Format Report Generator](report-generator.md) — Template Method, Strategy, and related patterns coordinate cache hits, single-flight generation, sealed snapshots, and format rendering.
- [Moderated Multi-Room Chat Router](chat-router.md) — Mediator, Chain of Responsibility, Observer, and Memento coordinate screening, room delivery, moderation, and reversible state.

## Architecture-only

- [Extraction-Ready Modular Monolith for Orders](modular-monolith-orders.md) — Modular Monolith, Hexagonal, and Layered architecture enforce calls and data ownership without premature service operations.
- [Replayable Event-Driven Payments](event-driven-payments.md) — Microservices, Event-Driven Architecture, and CQRS + Event Sourcing provide duplicate-safe processing, projection freshness, and side-effect-free audit replay.

## Mixed

- [Isolated Multi-Tenant SaaS with Spiky Load](multi-tenant-saas.md) — Vertical Slice, Hexagonal, Microservices, Serverless, and Event-Driven patterns address verified tenant context, isolation, regional ownership, and bounded bursts.
