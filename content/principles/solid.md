# SOLID Principles

## 1. Single Responsibility Principle (SRP)

**Definition.** A module should have one reason to change: it owns a single responsibility and the knowledge behind it. Responsibility means a cohesive change axis or actor served, not an arbitrary rule that every class has only one method.

**Rationale.** When a unit does several unrelated things, a change to one forces re-testing and re-deploying the others, and the unit accumulates unrelated dependencies. Splitting by responsibility keeps change impact small and makes the code easier to name, test, and replace, at the cost of additional boundaries to understand. SRP focuses on one module's reason to change; Separation of Concerns draws boundaries between concerns across the wider system.

**Example.** An `Invoice` class initially computes totals and renders PDFs, so a tax-rule change and a layout change both modify it. Split it into `Invoice` (totals) and `InvoicePrinter` (rendering), with the printer depending on invoice data rather than the invoice invoking PDF code. A tax change now runs the invoice tests without touching rendering, while a PDF-header change runs the printer tests without altering totals; the trade-off is one more class and an explicit data contract between them.

**Anti-pattern / failure mode.** A "god object" or service class that grows a new method for every feature request, with unrelated fields and imports piling up. The opposite extreme—one tiny class per operation with no independent change axis—adds navigation without reducing risk. Review signal: unrelated public methods and merge conflicts, or a feature change scattered across many trivial wrappers.

**Related.** [Separation of Concerns](general-design.md#9-separation-of-concerns-soc), [High Cohesion, Low Coupling](architecture.md#28-high-cohesion-low-coupling), [Modularity](architecture.md#29-modularity-principle).

## 2. Open/Closed Principle (OCP)

**Definition.** Software entities should be open for extension but closed for modification: new behavior at a demonstrated variation point is added by writing new code, not by repeatedly editing stable, tested code.

**Rationale.** Editing working dispatch code for every variant risks regressions and forces re-testing unrelated paths. Interfaces, hooks, and strategies localize variation, but they also add indirection, so OCP does not prohibit modifying code when the shared contract itself changes or when a simple branch is sufficient. KISS can favor two stable branches; OCP becomes valuable when new variants recur and their contract is genuinely stable.

**Example.** A `ReportExporter` that already exports CSV would otherwise gain `if (type == "pdf")` branches for PDF. Define an `Exporter` contract and add a `PdfExporter` implementation plus its registration instead; the export loop still validates the report and delegates without knowing the format. Adding PDF therefore leaves the loop and CSV implementation unchanged, while a change to the shared `Report` contract still legitimately affects every exporter.

**Anti-pattern / failure mode.** Repeated `switch`/`if-else` chains on a type tag that grow with every new variant, or speculative plugin interfaces around behavior that never varies. Review signal: a central function modified in every variant PR, or extension hooks with no real implementations and more wiring than behavior.

**Related.** [Strategy pattern](../patterns/behavioral/strategy.md), [Dependency Inversion](#5-dependency-inversion-principle-dip), [Composition over Inheritance](general-design.md#12-composition-over-inheritance), [KISS](general-design.md#7-kiss-keep-it-simple-stupid).

## 3. Liskov Substitution Principle (LSP)

**Definition.** Subtypes must be substitutable for their base types without violating the caller's correctness expectations: every operation promised by the base contract must remain valid for the subtype.

**Rationale.** Inheritance is a behavioral contract, not just code reuse. This is the inheritance-specific application of Design by Contract: a subtype must not strengthen preconditions, weaken postconditions, or add surprising failure modes, or polymorphic code breaks only for particular implementations. Honoring the contract keeps abstraction honest, though it can require modeling two concepts separately instead of reusing an attractive base class.

**Example.** A client resizes any `Rectangle` by setting width `4` and height `5`, then expects area `20`. If `Square` inherits that mutable interface and keeps both sides equal, setting the height changes the width and the area becomes `25`, breaking the client. Prefer a common read-only `Shape` contract with `area()`, or separate `Rectangle` and `Square` value types; the client can then rely on every supported operation rather than adding a square-specific check.

**Anti-pattern / failure mode.** Overriding methods to throw `UnsupportedOperationException`, narrowing accepted inputs, or silently weakening result guarantees. Review signal: `instanceof` checks scattered in client code, or base-type tests that fail when run against a subtype.

**Related.** [Program to an Interface](general-design.md#15-program-to-an-interface-not-an-implementation), [Interface Segregation](#4-interface-segregation-principle-isp), [Defensive Programming](general-design.md#17-defensive-programming).

## 4. Interface Segregation Principle (ISP)

**Definition.** Clients should not be forced to depend on interfaces they do not use. Split wide interfaces into smaller contracts shaped around coherent client roles.

**Rationale.** A fat interface couples every client and implementer to methods it never calls, so a change to one method can force unrelated implementers to change or be re-tested. Narrow interfaces keep dependencies precise and evolution independent, while excessive fragmentation creates its own navigation and composition cost. SRP asks why the implementing module changes; ISP asks how much of that contract each consumer must know.

**Example.** A scheduler and a cafeteria both use one `Worker` interface with `work()` and `eat()`, forcing a robot to provide a meaningless `eat()` stub. Split it into `Workable` and `Feedable`: the scheduler accepts only `Workable`, the cafeteria accepts `Feedable`, and the robot implements only `Workable`. Adding a meal preference now changes the cafeteria contract without touching the robot or scheduler, at the cost of maintaining two focused contracts.

**Anti-pattern / failure mode.** A "kitchen sink" interface accumulating methods for every consumer, with implementers leaving no-op stubs, or one-method interfaces created mechanically without distinct clients. Review signal: many `UnsupportedOperationException` implementations, empty methods, or consumers importing a broad contract for one call.

**Related.** [Single Responsibility](#1-single-responsibility-principle-srp), [Liskov Substitution](#3-liskov-substitution-principle-lsp), [High Cohesion, Low Coupling](architecture.md#28-high-cohesion-low-coupling), [Program to an Interface](general-design.md#15-program-to-an-interface-not-an-implementation).

## 5. Dependency Inversion Principle (DIP)

**Definition.** High-level policy and low-level implementation details should both depend on abstractions rather than the policy depending directly on concrete infrastructure. The application owns the contract it needs, and adapters depend inward on that contract.

**Rationale.** If high-level policy constructs or imports low-level details, provider and framework changes leak into business rules. Depending on an application-owned abstraction keeps the core stable and lets databases, gateways, frameworks, and devices vary behind adapters. Programming to an interface describes the local call boundary; DIP additionally governs ownership and the direction of dependencies, and neither justifies wrapping every stable value in an interface.

**Example.** An `OrderService` initially constructs `StripeClient`, so its authorization tests require network setup and a provider change edits order policy. Introduce an application-owned `PaymentGateway` contract, inject a `StripePaymentGateway` adapter at the composition root, and use a fake gateway in unit tests. The tests can now return a deterministic approval without network access, and replacing Stripe changes the adapter and wiring rather than order rules; the added abstraction is justified by this volatile external boundary.

**Anti-pattern / failure mode.** `new`-ing concrete dependencies inside business logic, importing database or HTTP clients into domain classes, or creating pass-through interfaces whose only purpose is to imitate every concrete method. Review signal: domain modules cannot be unit-tested without real infrastructure, or a provider SDK type appears in the application's public contract.

**Related.** [Hexagonal Architecture](architecture.md#23-hexagonal-architecture-ports-and-adapters), [Clean Architecture](architecture.md#24-clean-architecture-principle), [Program to an Interface](general-design.md#15-program-to-an-interface-not-an-implementation), canonical [Hexagonal architecture](../architecture/application/hexagonal.md).
