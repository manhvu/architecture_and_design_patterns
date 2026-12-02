# General Software Design Principles

## 6. DRY (Don't Repeat Yourself)

**Definition.** Avoid duplicating knowledge or logic; keep a single authoritative representation of each concept. DRY concerns rules that must remain consistent, not merely text that looks similar today.

**Rationale.** Duplicated knowledge means one business change must be made in many places, and the copies drift. One representation keeps behavior consistent and reduces the surface for bugs, but a shared abstraction also couples its consumers. Unlike Single Source of Truth's broader concern with authoritative data and facts, DRY focuses on representing knowledge once; KISS and YAGNI can favor leaving small, independently evolving calculations alone rather than creating a speculative shared abstraction.

**Example.** Web checkout, mobile checkout, and invoice previews each copy a `10%` discount formula, but only two copies include its `$20` cap. Move the rule behind one tested `DiscountPolicy` that all three call. When the cap changes, one policy edit and contract test update every path consistently; the trade-off is that consumers now share a release and contract, so an unrelated report calculation should not be forced into that policy just because its formula also contains `0.10`.

**Anti-pattern / failure mode.** Copy-paste programming where the same calculation appears in controllers, services, and reports with small accidental differences, or premature deduplication that combines unrelated rules because their syntax matches. Review signal: a rule change requires searching for near-identical blocks, or a shared helper accumulates flags for each consumer.

**Related.** [Single Source of Truth](development.md#90-single-source-of-truth-ssot), [Common Closure](architecture.md#32-common-closure-principle-ccp), [KISS](#7-kiss-keep-it-simple-stupid), [YAGNI](#8-yagni-you-arent-gonna-need-it).

## 7. KISS (Keep It Simple, Stupid)

**Definition.** Prefer the smallest design that solves the current problem correctly, including its error handling and operational needs. Simple means easy to reason about, not merely few lines or missing necessary safeguards.

**Rationale.** Complex designs are harder to understand, test, and change; each mechanism should earn its cost with a demonstrated requirement. YAGNI asks whether behavior is needed at all, while KISS asks how to implement required behavior with the least sufficient mechanism. DRY may justify sharing a real rule, but KISS rejects an abstraction whose coupling and indirection cost more than the duplication it removes.

**Example.** A shipping calculator has exactly two approved rules: standard delivery costs `$8`, and orders over `$100` ship free. A small pure function with one threshold branch and tests for both sides of the threshold expresses those rules directly; a configurable rule engine would instead require schemas, loaders, registrations, and engine tests before producing the same answer. If genuinely different rule types arrive later, the team can refactor then, accepting a small future change instead of maintaining unused machinery now.

**Anti-pattern / failure mode.** Premature abstraction through frameworks, plugins, and indirection for hypothetical needs, or cryptic cleverness that makes the implementation shorter but less understandable. Review signal: configuration and wiring are harder to read than the rules, or a new developer cannot predict the result from the main execution path.

**Related.** [YAGNI](#8-yagni-you-arent-gonna-need-it), [DRY](#6-dry-dont-repeat-yourself), [Economy of Mechanism](security.md#67-economy-of-mechanism), [Open/Closed](solid.md#2-openclosed-principle-ocp).

## 8. YAGNI (You Aren't Gonna Need It)

**Definition.** Do not implement functionality or extension machinery until a real requirement needs it; defer speculative features while keeping the current design open to straightforward change.

**Rationale.** Unused features still cost design, implementation, testing, security review, and maintenance, and their assumptions constrain future change. YAGNI removes unneeded scope, KISS simplifies required scope, and DRY consolidates duplicated knowledge only after that knowledge actually exists. Deferral is not permission to ignore an already known requirement, skip essential correctness, or hard-code an assumption that makes the required next step prohibitively expensive.

**Example.** A store sells and settles only in USD, with no approved second-currency requirement. Keep totals in USD cents and omit exchange-rate providers, per-currency rounding tables, and dormant currency switches rather than building an untested multi-currency subsystem. When EUR sales become a requirement, introduce a currency-aware money type, explicit conversion policy, and migration as one reviewed change; until then, users encounter no half-supported currency choices and the team maintains no unused conversion path.

**Anti-pattern / failure mode.** "Just in case" features and hooks that are never exercised, or using YAGNI to avoid validation and tests for behavior already required. Review signal: configuration flags, providers, or extension points with no caller or acceptance scenario, while current requirements still lack coverage.

**Related.** [KISS](#7-kiss-keep-it-simple-stupid), [DRY](#6-dry-dont-repeat-yourself), [Small Batch](development.md#87-small-batch-principle), [Open/Closed](solid.md#2-openclosed-principle-ocp).

**Decision view: DRY, KISS, and YAGNI.** First remove speculative scope; then decide whether required copies embody the same changeable rule before choosing a shared mechanism. A "no" answer does not license duplicated business knowledge—it means the code is not yet proven to represent that knowledge.

```mermaid
flowchart TD
  Start["Proposed behavior or abstraction"] --> Needed{"Is the behavior<br/>required now?"}
  Needed -->|No| Defer["Defer it: YAGNI<br/>record the triggering requirement"]
  Needed -->|Yes| SameRule{"Do copies represent one rule<br/>that must change together?"}
  SameRule -->|Yes| Unify["Use one authoritative rule: DRY<br/>keep its consumer contract simple"]
  SameRule -->|No: merely similar or independent| Separate["Keep independent code separate<br/>avoid forced coupling"]
  Unify --> Simple["Use the smallest correct mechanism: KISS"]
  Separate --> Simple
```

**Text equivalent.** Defer behavior with no current requirement (YAGNI). For required behavior, consolidate copies only when they embody one rule with the same change driver (DRY); leave merely similar, independently evolving code separate. In either case, choose the smallest correct implementation rather than an engine or framework without demonstrated need (KISS).

## 9. Separation of Concerns (SoC)

**Definition.** Separate a system into distinct areas of responsibility so unrelated concerns do not mix in the same module or execution path.

**Rationale.** Mixed concerns make changes risky because a fix in one area can break another and tests must reproduce every dependency at once. Clear boundaries let each part evolve and be tested independently, but boundaries should follow real concerns rather than a fixed layer-count template. SoC organizes concerns across a system or feature; SRP gives an individual module one cohesive reason to change within that organization.

**Example.** A `POST /orders` handler initially parses JSON, calculates pricing, writes SQL, and sends email. Give the HTTP adapter input/output translation, the order service pricing and acceptance rules, a repository persistence, and a notifier delivery after acceptance. A pricing change can now be tested without HTTP, SQL, or SMTP, and a storage change stays in the repository adapter; the trade-off is explicit orchestration among several boundaries instead of one self-contained handler.

**Anti-pattern / failure mode.** A controller that validates input, computes pricing, writes to the database, and sends email, or mechanical layering that forwards every call without isolating any decision. Review signal: one function has several independent reasons to change, or a pricing-rule test must boot unrelated infrastructure.

**Related.** [Single Responsibility](solid.md#1-single-responsibility-principle-srp), [High Cohesion, Low Coupling](architecture.md#28-high-cohesion-low-coupling), [Dependency Inversion](solid.md#5-dependency-inversion-principle-dip), canonical [Hexagonal architecture](../architecture/application/hexagonal.md).

## 10. Principle of Least Astonishment (POLA)

> General-behavior scope — for API-surface predictability see [Principle of Least Surprise (#79)](api.md#79-principle-of-least-surprise).

**Definition.** Software behavior should match the expectations established by names, types, documentation, and domain conventions; avoid surprising side effects and inconsistent behavior.

**Rationale.** Surprises cause misuse because callers reasonably rely on what an operation appears to promise. Predictable behavior reduces cognitive load and makes components trustworthy, although familiarity should not override an explicitly documented safety or domain rule. POLA concerns general program behavior; its API counterpart applies the same expectation-management discipline to public API surfaces.

**Example.** A `save()` method currently persists a profile and silently sends a notification, so a caller that only wants persistence must suppress an undocumented side effect. Make `save()` persist only and have the workflow call `notify()` explicitly after commit, or name a genuinely combined command `saveAndNotify()` with documented retry semantics. Saving in a test now produces no unexpected messages, while notification remains visible in the workflow; the trade-off is slightly more orchestration or a longer, more precise name.

**Anti-pattern / failure mode.** Hidden side effects in getters or query methods, names that omit consequential behavior, and inconsistent conventions across similar operations. Review signal: callers add defensive workarounds or cannot predict effects without reading the implementation.

**Related.** [Principle of Least Surprise](api.md#79-principle-of-least-surprise), [API Consistency](api.md#82-api-consistency-principle), [Explicit over Implicit](#19-explicit-over-implicit).

## 11. Law of Demeter (LoD)

**Definition.** Objects should communicate primarily with their immediate collaborators; avoid reaching through chains of objects to distant parts of the system.

**Rationale.** Long navigation chains couple callers to intermediate representations and break when those structures change. Talking to direct collaborators keeps coupling shallow and encapsulation intact, but the rule concerns structural knowledge rather than counting dots. Moving every chain into a forwarding method can hide the same coupling while bloating the immediate collaborator.

**Example.** Checkout initially calls `order.getCustomer().getAddress().getCity()` to calculate shipping. Ask the direct collaborator for `order.getShippingCity()` instead, or pass a cohesive shipping destination to the calculator. If the address representation later gains an intermediate location object, checkout remains unchanged and only the order/destination mapping changes; the trade-off is an additional intention-revealing operation, which is worthwhile only when it represents a real shipping need rather than a wrapper for every distant field.

**Anti-pattern / failure mode.** "Train wreck" getter chains across several objects, or classes full of shallow forwarding methods added only to satisfy a style rule. Review signal: caller code must know the shape of several representations and breaks when an intermediate type changes.

**Related.** [Encapsulation](#13-encapsulation-principle), [Information Hiding](#14-information-hiding-principle), [High Cohesion, Low Coupling](architecture.md#28-high-cohesion-low-coupling).

## 12. Composition over Inheritance

**Definition.** Prefer assembling behavior through composed, focused collaborators rather than deep inheritance hierarchies; use inheritance when a stable behavioral is-a contract is the actual relationship.

**Rationale.** Inheritance fixes a parent-child dependency and can create fragile base classes whose changes ripple through subclasses. Composition makes the varying part an explicit dependency that can be replaced independently, though it adds delegation and wiring. It supports the Open/Closed Principle when variants exist, while LSP remains the test for any inheritance that is retained.

**Example.** A game initially defines `SwordCharacter` and `BowCharacter`; adding unarmed combat would require another subclass, and changing equipment requires a different object type. Give `Character` a `Weapon` collaborator and select `Sword`, `Bow`, or `Unarmed` when assembling it. The character tests can use a fake weapon, and equipment can change without rewriting character behavior; the cost is a weapon contract and delegation instead of inherited attack methods.

**Anti-pattern / failure mode.** Deep inheritance trees where subclasses override most inherited methods, or composition graphs assembled without clear contracts and ownership. Review signal: a base-class change breaks unrelated subclasses, or a composed object merely exposes every method of every part with no cohesive role.

**Related.** [Open/Closed](solid.md#2-openclosed-principle-ocp), [Dependency Inversion](solid.md#5-dependency-inversion-principle-dip), [Liskov Substitution](solid.md#3-liskov-substitution-principle-lsp), [Strategy pattern](../patterns/behavioral/strategy.md).

## 13. Encapsulation Principle

**Definition.** Hide internal state and implementation details behind controlled operations that protect invariants and expose what callers may legitimately do.

**Rationale.** Uncontrolled access lets callers put objects into invalid states and couples them to representation. Controlled operations preserve invariants and allow representation to change, but getters and setters for every field merely rename public state. Encapsulation primarily protects an object's state and invariants; Information Hiding protects any volatile design decision behind a stable boundary.

**Example.** An account with a public mutable `balance` can be set to `-100` without any rule running. Make the state private and expose `deposit()` and `withdraw()`; from a balance of `100`, `withdraw(150)` returns an insufficient-funds error and leaves the balance at `100`, while `withdraw(40)` commits a balance of `60`. Callers now cannot bypass the invariant, and the implementation can later derive balance from ledger entries without changing the operation contract.

**Anti-pattern / failure mode.** Public mutable state with external code enforcing rules, anemic objects whose setters permit invalid states, or invariant checks that validate but do not prevent partial mutation. Review signal: several callers repeat the same state checks, or an invalid value remains observable after a rejected operation.

**Related.** [Information Hiding](#14-information-hiding-principle), [Program to an Interface](#15-program-to-an-interface-not-an-implementation), [Defensive Programming](#17-defensive-programming).

## 14. Information Hiding Principle

**Definition.** Hide design decisions likely to change behind stable boundaries; keep volatile details and implementation-specific types out of public contracts.

**Rationale.** By hiding what changes, a module limits the blast radius of replacement to its adapter or implementation. A stable boundary must expose the caller's needed capability rather than an implementation-shaped clone, or the secret still leaks. Encapsulation protects state and invariants, Information Hiding conceals changeable decisions, and Dependency Inversion directs source dependencies toward the stable abstraction.

**Example.** An order query API initially returns ORM rows, so replacing SQL with a document store changes every caller's field access and query assumptions. Introduce an `OrderRepository` that accepts domain criteria and returns domain `Order` values, then implement separate SQL and document adapters verified against the same contract tests. The storage swap now changes the adapter and composition wiring rather than order consumers; the trade-off is maintaining a useful domain query contract instead of passing arbitrary storage queries through.

**Anti-pattern / failure mode.** Leaking database schemas, file formats, ORM sessions, or third-party types through public APIs, or creating a generic repository so broad that it hides no storage decision. Review signal: a library or storage-version change forces broad consumer edits.

**Related.** [Encapsulation](#13-encapsulation-principle), [Dependency Rule](architecture.md#22-dependency-rule), [Dependency Inversion](solid.md#5-dependency-inversion-principle-dip), [Program to an Interface](#15-program-to-an-interface-not-an-implementation).

## 15. Program to an Interface, Not an Implementation

**Definition.** Depend on the contract a collaborator provides rather than its concrete implementation, so compatible implementations can vary without changing the caller.

**Rationale.** Concrete dependencies lock callers to construction details and make substitution, testing, and evolution difficult. A useful abstraction captures caller semantics—including outputs and failure behavior—not just method names. Programming to an interface governs a consumer's local dependency; DIP additionally places that abstraction so high-level policy does not depend on low-level infrastructure, and neither principle requires an interface for a single stable value or helper.

**Example.** Alerting initially constructs `EmailNotifier`, so testing alert policy requires SMTP and switching to SMS edits the alert code. Make the caller accept a `Notifier` contract, choose `EmailNotifier` or `SmsNotifier` at the composition root, and inject a recording fake in tests. The alert tests can assert the delivered message without a network, and adding a webhook changes wiring plus a new implementation rather than alert policy; the contract must still define whether delivery is synchronous and how failure is reported.

**Anti-pattern / failure mode.** Direct instantiation or static calls to concrete infrastructure in business logic, or pass-through interfaces added mechanically to every class. Review signal: behavior cannot be tested with a fake, or callers perform concrete-type checks to recover functionality missing from the contract.

**Related.** [Dependency Inversion](solid.md#5-dependency-inversion-principle-dip), [Liskov Substitution](solid.md#3-liskov-substitution-principle-lsp), [Information Hiding](#14-information-hiding-principle), [Hexagonal Architecture](architecture.md#23-hexagonal-architecture-ports-and-adapters), [Strategy pattern](../patterns/behavioral/strategy.md).

## 16. Fail Fast Principle

**Definition.** Detect and report errors as early as possible at the boundary where the failed assumption is known, before invalid work propagates or causes side effects.

**Rationale.** Late failures are harder to diagnose and may leave partial state far from their cause. Early detection keeps errors local and recovery clear, but expected input errors should return useful validation results while broken programmer invariants may warrant an assertion or alert. Defensive Programming supplies the checks and recovery policy; Fail Fast determines when and where a violated assumption becomes visible.

**Example.** An import API initially accepts a request without `tenant_id`, enqueues it, and fails hours later after earlier rows have already been processed. Validate the required identifier and payload at the API boundary, return a `400` naming the missing field, and do not enqueue a job. Operators can now correlate the rejection with the request and no partial import exists; an unexpected invariant failure inside a valid job still fails visibly rather than being converted into an empty successful result.

**Anti-pattern / failure mode.** Swallowing errors, returning nulls as ambiguous failure signals, deferring validation until after side effects, or crashing on recoverable user mistakes without a useful error. Review signal: bad input creates downstream jobs or records, and the eventual error cannot identify the originating field or request.

**Related.** [Defensive Programming](#17-defensive-programming), [Fail Securely](security.md#66-fail-securely), [Postel's Law](api.md#78-postels-law-robustness-principle).

## 17. Defensive Programming

**Definition.** Anticipate invalid inputs and unexpected states; validate assumptions at trust boundaries and handle edge cases with deliberate rejection, recovery, or assertion policies.

**Rationale.** External data, races, and partial failures make unchecked assumptions unreliable. Checks for null or empty inputs, ranges, and internal invariants keep faults from becoming silent corruption, but duplicating every check at every layer obscures the happy path. Fail Fast complements defense by exposing violations promptly; silent clamping is defensive only when saturation is an explicit domain rule, not when it hides malformed input.

**Example.** A CSV importer receives one valid row and one row with an empty quantity. At the file boundary, validate required fields and ranges, report the invalid row number, and use an all-or-nothing transaction when the import contract forbids partial results. The invalid request therefore inserts no rows and returns a precise validation report. For a separate fully valid file, the import updates stock and preserves an internal assertion that imported plus rejected counts equal input rows; if a sensor API instead defines values above a limit as saturated, it may clamp them explicitly and record that policy.

**Anti-pattern / failure mode.** Assuming inputs are always valid, trusting internal callers blindly, silently coercing invalid values, or sprinkling redundant checks so deeply that no layer owns validation. Review signal: malformed but plausible input causes crashes or corrupt state, or logs contain successful imports with unexplained value changes.

**Related.** [Fail Fast](#16-fail-fast-principle), [Complete Mediation](security.md#65-complete-mediation), [Postel's Law](api.md#78-postels-law-robustness-principle).

## 18. Principle of Least Privilege (PoLP)

> Identity/access scope (who may do what) — for minimizing shared infrastructure see [Least Common Mechanism (#68)](security.md#68-least-common-mechanism), and for splitting critical actions see [Separation of Privilege (#69)](security.md#69-separation-of-privilege).

**Definition.** Grant each identity and component only the permissions and data access necessary for its task, for only as long as that access is needed.

**Rationale.** Excess permissions amplify the impact of a bug, mistaken operation, or breach. Minimal, scoped permissions contain damage and reduce attack surface, at the cost of managing narrower roles and credentials. Least Privilege limits what one identity may do; Separation of Privilege requires independent authorities for a critical action, and Least Common Mechanism reduces infrastructure shared between principals.

**Example.** A report generator currently uses the database admin account, although it only reads two reporting views. Issue it a role with `SELECT` on exactly those views and no schema or write privileges. Its normal report still succeeds, but an attempted `DELETE` is denied and compromise of the generator cannot alter orders; the remaining trade-off is that the reporting views may still contain sensitive data, so their columns and credential lifetime also need review.

**Anti-pattern / failure mode.** Shared admin accounts, wildcard permissions, long-lived credentials, and services running as root. Review signal: a compromised low-risk component can alter critical data, or its effective grants cannot be explained by a current task.

**Related.** [Zero Trust](security.md#62-zero-trust-principle), [Defense in Depth](security.md#63-defense-in-depth), [Separation of Privilege](security.md#69-separation-of-privilege), [Least Common Mechanism](security.md#68-least-common-mechanism).

## 19. Explicit over Implicit

**Definition.** Make consequential behavior, dependencies, state ownership, and overrides visible at the point where reviewers need to understand or change them.

**Rationale.** Hidden resolution and global state make execution difficult to trace and tests order-dependent. Explicit wiring exposes missing dependencies and effects, although it adds construction boilerplate and need not reject a framework whose wiring remains inspectable. Explicit over Implicit and Convention over Configuration address different costs: make exceptional or consequential choices visible, while letting documented conventions remove repetitive routine setup.

**Example.** A `CheckoutService` initially resolves its clock and payment gateway from a global registry, so a test can silently use real time or inherit another test's gateway. Require `Clock` and `PaymentGateway` constructor arguments and wire them at the composition root. A test now visibly supplies a fixed clock and fake gateway to produce a deterministic timeout result without global cleanup; the trade-off is more constructor wiring in exchange for dependencies that can be reviewed and checked before execution.

**Anti-pattern / failure mode.** Magic strings, hidden global state, implicit overrides, and auto-wiring whose selected implementation cannot be explained. Review signal: reviewers ask "where does this come from?", tests depend on execution order, or changing behavior requires discovering undocumented naming rules.

**Related.** [Convention over Configuration](#20-convention-over-configuration), [Dependency Inversion](solid.md#5-dependency-inversion-principle-dip), [Explicit State Ownership](beam-otp.md#110-explicit-state-ownership), [Principle of Least Astonishment](#10-principle-of-least-astonishment-pola).

## 20. Convention over Configuration

**Definition.** Use documented, discoverable defaults for routine structure and naming so common cases need little configuration, while retaining explicit overrides for meaningful exceptions.

**Rationale.** Repeating standard mappings wastes effort and invites configuration drift. Defaults capture the common case and make projects easier to navigate, but invisible discovery rules become magic. Convention over Configuration removes boilerplate for predictable choices; Explicit over Implicit keeps consequential behavior and nonstandard overrides visible, so the principles work together rather than forming an either-or rule.

**Example.** A framework previously required every controller to repeat a route registration block. Adopt a standard controller directory and route-naming convention: adding `AdminOrdersController` there produces the documented admin-orders route without registration, and a generated route listing lets developers verify that mapping. A controller with a genuinely different public path uses an explicit route override; the common case has less configuration, while a misplaced file that yields a `404` can be diagnosed from the listing and convention documentation.

**Anti-pattern / failure mode.** Over-configured systems where every default must be restated, or hidden conventions with no discovery tool, documentation, or explicit escape hatch. Review signal: long configuration files duplicate standard structure, or renaming an ordinary file silently changes security-sensitive routing without a visible mapping.

**Related.** [Explicit over Implicit](#19-explicit-over-implicit), [API Consistency](api.md#82-api-consistency-principle), [KISS](#7-kiss-keep-it-simple-stupid), [Principle of Least Astonishment](#10-principle-of-least-astonishment-pola).
