# Content Review Matrix

Baseline verified on 2026-12-02: 73 reader-facing Markdown sources, 68 mdBook entries, 51 Mermaid blocks (all flowcharts), 23 GoF patterns, 13 architectures, 110 principles, 6 capstones, and 92 runnable examples.

Status values: **Pending** = not yet enriched; **Done** = prose, visuals where required, links, and batch verification complete. Templates and purely navigational sources require review but do not require behavioral diagrams.

| # | Source | Primary review focus | Status |
|---:|---|---|---|
| 1 | `README.md` | Align purpose, study path, commands, and next actions with `index.md`. | Done |
| 2 | `index.md` | Align purpose, study path, commands, and next actions with `README.md`. | Done |
| 3 | `content/MAPPING.md` | Clarify canonical editing and generated/symlinked viewing rules. | Done |
| 4 | `examples/gallery.md` | Review generated orientation and links; never hand-edit output. | Done |
| 5 | `examples/elixir/README.md` | Add lesson/gallery routes and clarify run outcomes. | Done |
| 6 | `examples/dart/README.md` | Add lesson/gallery routes and clarify run outcomes. | Done |
| 7 | `examples/go/README.md` | Add lesson/gallery routes and clarify run outcomes. | Done |
| 8 | `examples/rust/README.md` | Add lesson/gallery routes and clarify run outcomes. | Done |
| 9 | `guides/CONTRIBUTING.md` | Add reasoning, scenario-handoff, diagram, and verification standards. | Done |
| 10 | `guides/github-pages.md` | Document the complete documentation and browser-render checks. | Done |
| 11 | `guides/selection.md` | Add decision visuals, practice router, and principle-tension guidance. | Done |
| 12 | `content/patterns/TEMPLATE.md` | Require labeled structure, traced behavior, and distinct section purposes. | Done |
| 13 | `content/patterns/creational/README.md` | Replace list-only orientation with prerequisites and a learning route. | Done |
| 14 | `content/patterns/creational/abstract-factory.md` | Add scenario handoff, labeled family structure, and creation collaboration. | Done |
| 15 | `content/patterns/creational/builder.md` | Add scenario handoff, labeled roles, and staged build/validation flow. | Done |
| 16 | `content/patterns/creational/factory-method.md` | Add scenario handoff, labeled roles, and creation/delegation flow. | Done |
| 17 | `content/patterns/creational/prototype.md` | Add scenario handoff, labeled roles, and clone/copy boundary flow. | Done |
| 18 | `content/patterns/creational/singleton.md` | Add scenario handoff, labeled ownership, and concurrent access flow. | Done |
| 19 | `content/patterns/structural/README.md` | Add prerequisites and a comparison-oriented learning route. | Done |
| 20 | `content/patterns/structural/adapter.md` | Label adaptation roles and trace translation/failure behavior. | Done |
| 21 | `content/patterns/structural/bridge.md` | Label two variation axes and trace abstraction delegation. | Done |
| 22 | `content/patterns/structural/composite.md` | Label tree roles and trace recursive traversal/failure behavior. | Done |
| 23 | `content/patterns/structural/decorator.md` | Label wrapping roles and trace layered call order. | Done |
| 24 | `content/patterns/structural/facade.md` | Label subsystem boundary and trace simplified orchestration. | Done |
| 25 | `content/patterns/structural/flyweight.md` | Label shared/intrinsic state and trace cache/factory behavior. | Done |
| 26 | `content/patterns/structural/proxy.md` | Label proxy/real roles and trace lazy/cache/guard alternatives. | Done |
| 27 | `content/patterns/behavioral/README.md` | Add prerequisites and a behavior-focused learning route. | Done |
| 28 | `content/patterns/behavioral/chain-of-responsibility.md` | Trace accept, reject, forwarding, and unhandled paths with labeled roles. | Done |
| 29 | `content/patterns/behavioral/command.md` | Trace queue/retry/compensation and correct the Strategy link. | Done |
| 30 | `content/patterns/behavioral/interpreter.md` | Label expression roles and trace evaluation with an invalid alternative. | Done |
| 31 | `content/patterns/behavioral/iterator.md` | Label traversal roles and trace paging/completion/close behavior. | Done |
| 32 | `content/patterns/behavioral/mediator.md` | Label colleague/mediator roles and trace routed collaboration. | Done |
| 33 | `content/patterns/behavioral/memento.md` | Label originator/caretaker roles and trace snapshot/restore boundaries. | Done |
| 34 | `content/patterns/behavioral/observer.md` | Distinguish registration from notification and trace failure isolation. | Done |
| 35 | `content/patterns/behavioral/state.md` | Separate structural roles from a real state transition view. | Done |
| 36 | `content/patterns/behavioral/strategy.md` | Map checkout to rate limiting and trace selection/delegation/failure. | Done |
| 37 | `content/patterns/behavioral/template-method.md` | Label skeleton/hook roles and trace fixed versus varying steps. | Done |
| 38 | `content/patterns/behavioral/visitor.md` | Label visitor/element roles and trace double dispatch and errors. | Done |
| 39 | `content/architecture/TEMPLATE.md` | Require topology plus timed behavior and concrete walkthroughs. | Done |
| 40 | `content/architecture/README.md` | Clarify application versus system tracks and prerequisites. | Done |
| 41 | `content/architecture/application/layered.md` | Label allowed layer dependencies and trace a request/failure path. | Done |
| 42 | `content/architecture/application/hexagonal.md` | Label ports/adapters and trace timeout/duplicate behavior. | Done |
| 43 | `content/architecture/application/clean.md` | Label use-case/entity boundaries and trace dependency direction. | Done |
| 44 | `content/architecture/application/vertical-slice.md` | Label feature boundaries and trace one slice end to end. | Done |
| 45 | `content/architecture/application/onion.md` | Label rings and trace inward-only dependency behavior. | Done |
| 46 | `content/architecture/application/mvc-mvvm-mvp.md` | Distinguish variants and trace UI update/failure behavior. | Done |
| 47 | `content/architecture/system/monolithic.md` | Label deployment/data ownership and trace scaling/failure limits. | Done |
| 48 | `content/architecture/system/modular-monolith.md` | Label module/data boundaries and trace extraction behavior. | Done |
| 49 | `content/architecture/system/microservices.md` | Label service/data ownership and trace retry/recovery behavior. | Done |
| 50 | `content/architecture/system/event-driven.md` | Add timed outbox/consumer failure flow and remove duplicate CQRS link. | Done |
| 51 | `content/architecture/system/serverless.md` | Label managed boundaries and trace cold-start/failure behavior. | Done |
| 52 | `content/architecture/system/soa.md` | Label service/governance boundaries and trace mediation/failure behavior. | Done |
| 53 | `content/architecture/system/cqrs-event-sourcing.md` | Label write/read/log ownership and trace projection recovery. | Done |
| 54 | `content/principles/TEMPLATE.md` | Require decision-mechanism-consequence examples and usable links. | Done |
| 55 | `content/principles/README.md` | Add category routing and guidance for resolving principle tensions. | Done |
| 56 | `content/principles/solid.md` | Enrich entries 1–5 with concrete consequences and linked relations. | Done |
| 57 | `content/principles/general-design.md` | Enrich entries 6–20 and compare related principles explicitly. | Done |
| 58 | `content/principles/architecture.md` | Enrich entries 21–33 while preserving canonical architecture summaries. | Done |
| 59 | `content/principles/distributed-systems.md` | Enrich entries 34–52 with worked CAP/retry decisions and selective visuals. | Done |
| 60 | `content/principles/performance.md` | Enrich entries 53–61 with measurable inputs, outcomes, and limits. | Done |
| 61 | `content/principles/security.md` | Enrich entries 62–69 with concrete threat/failure consequences. | Done |
| 62 | `content/principles/testing.md` | Enrich entries 70–77 with observable feedback and isolation outcomes. | Done |
| 63 | `content/principles/api.md` | Enrich entries 78–84 with compatibility decisions and consequences. | Done |
| 64 | `content/principles/development.md` | Enrich entries 85–92 with delivery decisions and feedback outcomes. | Done |
| 65 | `content/principles/functional.md` | Enrich entries 93–100 and add a selective side-effect pipeline visual. | Done |
| 66 | `content/principles/beam-otp.md` | Enrich entries 101–110 and add supervision crash/restart behavior. | Done |
| 67 | `content/practice/README.md` | Add prerequisites, entry routes, and brief/rubric usage guidance. | Done |
| 68 | `content/practice/order-pipeline.md` | Add capture/retry/commit/observer/refund workflow and worked outcome. | Done |
| 69 | `content/practice/report-generator.md` | Add cache/single-flight/snapshot workflow and worked outcome. | Done |
| 70 | `content/practice/chat-router.md` | Add screening/hide/restore workflow and worked outcome. | Done |
| 71 | `content/practice/modular-monolith-orders.md` | Add module/data boundaries and extraction workflow with outcome. | Done |
| 72 | `content/practice/event-driven-payments.md` | Add authorization/outbox/projection/replay workflow and outcome. | Done |
| 73 | `content/practice/multi-tenant-saas.md` | Add tenant routing/isolation/quota workflow and worked outcome. | Done |
