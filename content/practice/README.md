# Capstone Practice

> Part of the unified study index: [Home](../../index.md).

Six multi-pattern exercises that combine design and architecture patterns under realistic delivery constraints. Each capstone includes a scenario, required pattern combination, illustrative non-runnable sketch, and an observable review rubric.

## Design-only

- [Resilient E-Commerce Order Pipeline](order-pipeline.md) — Combine Builder, Strategy, Command, and Observer to separate order assembly, payment variants, refunds, and notifications.
- [Concurrent Multi-Format Report Generator](report-generator.md) — Combine Template Method, Strategy, and Prototype to isolate report jobs while caching and rendering across concurrent workers.
- [Moderated Multi-Room Chat Router](chat-router.md) — Combine Mediator, Chain of Responsibility, Observer, and Memento for screening, delivery, and reversible moderation.

## Architecture-only

- [Extraction-Ready Modular Monolith for Orders](modular-monolith-orders.md) — Combine Modular Monolith, Hexagonal, and Layered architecture to enforce boundaries without early service operations.
- [Replayable Event-Driven Payments](event-driven-payments.md) — Combine Microservices, Event-Driven Architecture, and CQRS + Event Sourcing for duplicate-safe processing and audit replay.

## Mixed

- [Isolated Multi-Tenant SaaS with Spiky Load](multi-tenant-saas.md) — Combine Vertical Slice, Hexagonal, Microservices, Serverless, and Event-Driven patterns for tenant isolation and elastic bursts.
