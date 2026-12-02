# Architecture Principles

Use these principles as complementary design questions: domain boundaries establish meaning and ownership, dependency rules constrain references, and cohesion principles shape modules around change and reuse. None of them requires a particular deployment style or framework.

## 21. Separation of Architecture and Implementation

**Definition.** Express architectural decisions as responsibilities, boundaries, allowed dependencies, data ownership, and observable policies rather than as framework mechanisms. Technology choices must satisfy those decisions and their constraints, but should not define the business policy itself.

**Rationale.** Frameworks and vendors change faster than domain obligations. Keeping the decision and its implementation separate lets teams replace a mechanism without rediscovering rules hidden in callbacks or configuration; it also makes the cost of the replacement visible at the boundary instead of across the codebase.

**Example.** Before, “validate orders in a Rails callback” lets a controller save an empty order while the web path rejects it through framework-specific behavior. After, the architectural rule is “order placement rejects an empty cart before the order store commits”; the web adapter returns 422 and a CLI adapter returns a nonzero result through the same use case. Moving from Rails to another delivery mechanism changes adapters and wiring, not the rejection rule, at the cost of maintaining explicit boundary contracts and translation.

**Anti-pattern / failure mode.** Diagrams that name only products, business rules embedded in lifecycle callbacks, or a claim that implementation constraints never matter. Review signal: a proposed framework migration requires reading callbacks to learn what the system is supposed to do.

**Related.** [Dependency Rule](#22-dependency-rule), [Information Hiding](general-design.md#14-information-hiding-principle), [Clean Architecture Principle](#24-clean-architecture-principle).

## 22. Dependency Rule

**Definition.** Source-code dependencies point toward stable, higher-level policy: inner domain and application code must not import outer UI, framework, or infrastructure code. Where the runtime call goes outward, an inner-owned interface inverts the source dependency.

**Rationale.** Volatile delivery and persistence details then change behind adapters without forcing policy edits. The rule is about compile-time direction, not merely drawing layers; injecting an outer implementation whose type is still imported by the core leaves the harmful dependency intact.

**Example.** Before, `Order` imports an ORM session and HTTP request type, so changing storage and running a pricing test both require framework setup. After, the use case accepts plain input and declares `OrderStore`; SQL and in-memory adapters implement that contract outside the core. The same domain test now runs without a database and a storage replacement changes the adapter plus contract tests, while mapping and composition-root wiring become explicit ongoing costs.

**Anti-pattern / failure mode.** Domain entities importing ORM, transport, or adapter types, or circular dependencies justified as “reusable shortcuts.” Review signal: dependency reports point outward, or a database change forces edits and recompilation in business-policy packages.

**Related.** [Stable Dependencies Principle](#30-stable-dependencies-principle-sdp), [Dependency Inversion](solid.md#5-dependency-inversion-principle-dip), [Clean Architecture Principle](#24-clean-architecture-principle).

## 23. Hexagonal Architecture (Ports and Adapters)

> Canonical treatment: [Hexagonal architecture](../architecture/application/hexagonal.md). This entry is a summary — see the canonical page for structure, rules, and trade-offs.

**Definition.** Isolate application policy behind core-owned ports, with driving adapters translating requests into use cases and driven adapters implementing storage, messaging, and provider needs.

**Rationale.** Ports make infrastructure substitutable and core behavior testable with fakes. They are justified by real variation or isolation needs; mapping, failure translation, and adapter contract tests are the price of that boundary.

**Example.** Before, `Checkout` calls a payment SDK directly and its tests require network access. After, the core calls `PaymentPort.authorize`, production wires a provider adapter, and tests wire a fake that returns approved or declined results. The same core test now exercises both outcomes offline and a provider change is confined to the adapter, though provider errors still need translation and real-adapter contract tests.

**Anti-pattern / failure mode.** Core code importing an SDK, or ports copied from vendor operations so their contracts leak provider types. Review signal: replacing an adapter changes core policy or core tests cannot run without infrastructure.

**Related.** [Dependency Rule](#22-dependency-rule), [Dependency Inversion](solid.md#5-dependency-inversion-principle-dip), canonical [Hexagonal Architecture](../architecture/application/hexagonal.md).

## 24. Clean Architecture Principle

> Canonical treatment: [Clean architecture](../architecture/application/clean.md). This entry is a summary — see the canonical page for rings, dependency rule, and trade-offs.

**Definition.** Arrange entities, use cases, interface adapters, and external drivers so source dependencies point inward and business rules remain independent of delivery and persistence mechanisms.

**Rationale.** Entities and use cases can express durable policy while outer rings translate transport and storage details. The separation pays off for long-lived, behavior-rich systems; four rings and repeated mapping can be unnecessary ceremony for small CRUD applications.

**Example.** Before, discount logic split across a controller and ORM callbacks produces different totals in web and batch checkout. After, one framework-free use case applies the entity rule and declares its gateways; web and batch adapters supply the same inputs. Both paths now return the same total and use-case tests run without framework startup, while each new delivery path still needs an adapter and data mapping.

**Anti-pattern / failure mode.** Controllers acquiring policy, use cases importing sessions or serializers, or adding rings without meaningful rules to protect. Review signal: behavior differs by entry point or business tests must boot the framework.

**Related.** [Dependency Rule](#22-dependency-rule), [Onion Architecture](#25-onion-architecture), [Separation of Architecture and Implementation](#21-separation-of-architecture-and-implementation), canonical [Clean Architecture](../architecture/application/clean.md).

## 25. Onion Architecture

> Canonical treatment: [Onion architecture](../architecture/application/onion.md). This entry is a summary — see the canonical page for rings and dependency rules.

**Definition.** Place a dependency-free domain model at the center, surround it with domain and application services, and keep infrastructure outside; each ring depends only inward and outer rings implement inner-owned interfaces.

**Rationale.** The arrangement protects meaningful domain invariants from UI and persistence churn. Like the canonical pattern, it is a dependency discipline rather than a requirement to create arbitrary projects, and thin domains may not justify its rings and mappings.

**Example.** Before, a pricing entity lazy-loads through an ORM, so an offline pricing check fails without a database. After, the model calculates from explicit values, an application service declares the repository it needs, and SQL or in-memory infrastructure supplies it. The offline and hosted checks now produce the same price without changing the model, at the cost of translating between aggregates and stored rows.

**Anti-pattern / failure mode.** Persistence annotations and framework sessions leaking into the center, or decorative rings around an anemic model. Review signal: domain code imports an outer ring or cannot execute without infrastructure.

**Related.** [Dependency Rule](#22-dependency-rule), [Clean Architecture Principle](#24-clean-architecture-principle), [Hexagonal Architecture](#23-hexagonal-architecture-ports-and-adapters), canonical [Onion Architecture](../architecture/application/onion.md).

## 26. Domain-Driven Design (DDD)

**Definition.** Model software around domain concepts, behavior, and invariants using a language shared by domain experts and developers; align code boundaries with the problem rather than with generic technical operations.

**Rationale.** A shared model reduces translation between requirements and code and puts rules beside the state they protect. DDD requires continuing domain collaboration and is most valuable where behavior is subtle; naming CRUD classes after business nouns alone does not create a domain model.

**Example.** Before, `StatusManager.updateStatus(3)` allows a shipped order to be cancelled because callers must know what status `3` means and which transitions are legal. After, experts and code use `Order.cancel()`, which rejects cancellation after shipment and records the domain result. Every caller now gets the same explicit refusal instead of an invalid state, while the team accepts the ongoing work of refining invariants and vocabulary with experts.

**Anti-pattern / failure mode.** Anemic entities plus procedural managers, different vocabularies in meetings and code, or imposing aggregates and domain events on simple forms without behavioral complexity. Review signal: invalid transitions are possible through generic setters or status updates.

**Related.** [Bounded Context Principle](#27-bounded-context-principle), [High Cohesion, Low Coupling](#28-high-cohesion-low-coupling), [Encapsulation](general-design.md#13-encapsulation-principle).

## 27. Bounded Context Principle

**Definition.** Give each domain model an explicit semantic and ownership boundary within which its terms and invariants are consistent; translate deliberately between contexts instead of assuming one universal model.

**Rationale.** A term such as “Customer” can legitimately have different attributes and rules in sales and billing. Context boundaries let those models evolve independently, but introduce integration contracts, identity mapping, and data-freshness decisions. A context is not automatically a separately deployed service.

**Example.** Before, one shared `Customer` entity accumulates optional `salesCreditLimit` and `billingTaxId` fields, so a billing schema change breaks sales tests. After, `Sales.Customer` and `Billing.Account` enforce only local rules and an anti-corruption translator maps the shared customer ID and published changes. Billing can revise tax data without recompiling the sales model, while both teams must now version and monitor the translation contract.

**Anti-pattern / failure mode.** One enterprise-wide entity with dozens of context-specific optional fields, or a new context for every class. Review signal: unrelated teams contend over one model, or duplicated contexts have no explicit translation and ownership.

**Related.** [Domain-Driven Design](#26-domain-driven-design-ddd), [Modularity Principle](#29-modularity-principle), canonical [Modular Monolith](../architecture/system/modular-monolith.md).

## 28. High Cohesion, Low Coupling

**Definition.** Keep responsibilities and decisions that belong together in one module while limiting what other modules must know about its internals; prefer narrow, explicit contracts over shared representation and control knowledge.

**Rationale.** Cohesion gives a change a clear home, and low coupling stops that change from propagating through unrelated code. Moving code together is not enough: a module that exposes every field or depends on a global registry remains coupled despite having few visible interfaces.

**Example.** Before, checkout, invoice, and reporting each implement tax rounding, so one rule change requires three edits and produces different totals during rollout. After, a tax module owns the rule and exposes a quote contract used by all three. The rule and its focused tests change once and every caller observes the same rounding, while creating a generic shared module for unrelated utilities would merely replace scattered logic with broad coupling.

**Anti-pattern / failure mode.** Shotgun surgery, feature envy, god modules, or “low coupling” achieved through global state and untyped shared maps. Review signal: one business change touches unrelated modules or consumers must mirror another module's internal decisions.

**Related.** [Single Responsibility](solid.md#1-single-responsibility-principle-srp), [Modularity Principle](#29-modularity-principle), [Common Closure Principle](#32-common-closure-principle-ccp), [Separation of Concerns](general-design.md#9-separation-of-concerns-soc).

## 29. Modularity Principle

**Definition.** Divide a system into components that can be understood and changed through explicit public contracts, with implementation details and data ownership hidden behind narrow interfaces.

**Rationale.** Enforced boundaries localize change, support focused tests and parallel work, and make dependencies reviewable. Modules can exist inside one deployable; splitting them into services before their contracts and ownership are clear adds distributed failure without creating better boundaries.

**Example.** Before, checkout and reporting import the payment provider client and query payment tables directly, so a provider schema change breaks both. After, a payments module exposes only `charge()` and `refund()` with domain results and owns provider and storage translation. The provider migration stays inside payments and consumer contract tests detect incompatible results, though the module must now version its public API and maintain boundary tests.

**Anti-pattern / failure mode.** A big ball of mud, namespace-only modules with shared tables and internals, or premature service extraction. Review signal: consumers bypass public APIs, a component cannot be tested alone, or its dependency graph contains cycles.

**Related.** [High Cohesion, Low Coupling](#28-high-cohesion-low-coupling), [Information Hiding](general-design.md#14-information-hiding-principle), [Bounded Context Principle](#27-bounded-context-principle), canonical [Modular Monolith](../architecture/system/modular-monolith.md).

## 30. Stable Dependencies Principle (SDP)

**Definition.** Arrange package dependencies so less stable components depend on more stable ones, not the reverse. Stability here reflects the impact of change and the dependents a component serves, not its age or how rarely developers happen to edit it.

**Rationale.** A heavily reused component that imports a volatile experiment inherits that experiment's breakage and release cadence. Reversing the reference through a stable contract confines rapid change to the outer implementation, although changing that widely used contract remains deliberately expensive.

**Example.** Before, the domain core imports an experimental recommendation plugin, so every plugin API revision breaks the core build. After, the plugin depends on a stable `ScoringPolicy` contract and is selected by outer wiring; experiments can replace the plugin without editing core policy. The observable trade-off is that a `ScoringPolicy` signature change now requires coordinated updates to all implementations, so it needs stronger review than a plugin-only change.

**Anti-pattern / failure mode.** A core library importing a rapidly changing plugin, or declaring a package “stable” merely because its code is old. Review signal: dependency graphs point from widely reused policy to volatile details and routine experiments trigger core releases.

**Related.** [Stable Abstractions Principle](#31-stable-abstractions-principle-sap), [Dependency Rule](#22-dependency-rule), [Dependency Inversion](solid.md#5-dependency-inversion-principle-dip).

## 31. Stable Abstractions Principle (SAP)

**Definition.** Components with many dependents and a strong need for stability should expose abstract, well-designed contracts so behavior can vary through implementations without repeatedly modifying the stable component.

**Rationale.** A stable concrete hub often becomes a bottleneck: every new variant edits code that everyone already depends on. Abstraction moves variation outward, but an interface for every class adds indirection without benefit when no real extension or substitution exists.

**Example.** Before, all reporting clients depend on one concrete `CsvReportExporter`; adding JSON requires editing its type branches and retesting every consumer. After, clients depend on a stable `ReportExporter` contract and composition wiring selects CSV or JSON implementations. JSON now arrives as a new implementation with focused tests, while changing the shared export contract still affects every client and therefore deserves a versioned migration.

**Anti-pattern / failure mode.** Stable god classes with growing type switches, or speculative one-to-one interfaces that merely mirror concrete methods. Review signal: every extension edits the same depended-on class, or abstractions leak implementation details and have no independent clients.

**Related.** [Stable Dependencies Principle](#30-stable-dependencies-principle-sdp), [Open/Closed Principle](solid.md#2-openclosed-principle-ocp), [Dependency Inversion](solid.md#5-dependency-inversion-principle-dip).

## 32. Common Closure Principle (CCP)

**Definition.** Group into one component the classes and policies that change for the same reason and at the same time, minimizing the number of components affected by a typical requirement change.

**Rationale.** Co-locating a decision turns a scattered, multi-release modification into one focused change with one test boundary. CCP is cohesion by expected change, not a license to combine unrelated code merely because it is convenient or technically similar.

**Example.** Before, checkout, invoice, and reporting packages each contain part of a rounding policy, so a tax-rule amendment needs three coordinated edits and can leave inconsistent totals. After, one `TaxPolicy` component owns the decision behind a narrow contract used by all three. The amendment and its regression tests land together and callers observe one rule, while consumers still need an intentional contract upgrade if they are versioned or deployed independently.

**Anti-pattern / failure mode.** A feature amendment requiring edits across many otherwise unrelated packages, or grouping by technical layer when the actual decisions change by business capability. Review signal: repeated multi-package pull requests and version-alignment work for one policy change.

**Related.** [Common Reuse Principle](#33-common-reuse-principle-crp), [Single Responsibility](solid.md#1-single-responsibility-principle-srp), [High Cohesion, Low Coupling](#28-high-cohesion-low-coupling), [DRY](general-design.md#6-dry-dont-repeat-yourself).

## 33. Common Reuse Principle (CRP)

**Definition.** Group classes that are reused together and keep classes with independent consumers in separate packages, so depending on one useful capability does not force adoption of unrelated code and dependencies.

**Rationale.** A package is a reuse and release boundary as well as a namespace. Narrow reuse units reduce transitive dependencies, rebuilds, and upgrades imposed on consumers; excessive splitting, however, creates version-management overhead without removing real coupling.

**Example.** Before, a `common` package contains both `Money` and a PDF reporting helper, so the ledger's dependency on `Money` also pulls in the PDF library and rebuilds for reporting changes. After, `money` and `reporting-kit` are separate packages. The ledger now changes only for money-contract updates and a PDF upgrade affects reporting consumers alone, at the cost of owning and versioning two explicit packages.

**Anti-pattern / failure mode.** A grab-bag `utils` package imported by everyone, or splitting every class despite all of them always being consumed together. Review signal: consumers install large unused transitive dependencies or rebuild for changes to features they never call.

**Related.** [Common Closure Principle](#32-common-closure-principle-ccp), [Interface Segregation](solid.md#4-interface-segregation-principle-isp), [Modularity Principle](#29-modularity-principle).

**Category relationship view — text equivalent.** Domain meaning (#26–27), expected change (#32), and actual reuse (#33) are separate inputs to a candidate module (#29); they can disagree, so none alone determines the final boundary. Dependency direction (#22, #30–31) then constrains how that module may reference others, while cohesion and coupling (#28) assess the result rather than guaranteeing it.

```mermaid
flowchart LR
  Meaning["Domain meaning<br/>DDD #26 / Context #27"] --> Candidate["Candidate module<br/>Modularity #29"]
  Change["Changes together<br/>CCP #32"] --> Candidate
  Reuse["Reused together<br/>CRP #33"] --> Candidate
  Candidate --> Quality["Cohesive, narrowly coupled<br/>#28"]
  Direction["Inward, stable dependencies<br/>#22 / SDP #30"] -. constrains .-> Candidate
  Abstraction["Stable contracts<br/>SAP #31"] -. supports .-> Direction
```
