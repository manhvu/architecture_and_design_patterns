# Development and Project Management Principles

## 85. Boy Scout Rule

**Definition.** Leave the code you touch modestly clearer and safer, using small behavior-preserving improvements alongside the intended change.

**Rationale.** Waiting for a separate cleanup project lets local friction accumulate until every delivery is expensive. Improving the immediate work area lowers the next change's cost while keeping review focused; unrelated rewrites instead hide the intended behavior change and increase regression risk.

**Example.** Before, a discount bug fix added another conditional around an ambiguous `calc` variable and duplicated rounding. After choosing a scoped cleanup alongside the fix, the developer renames the value to `discounted_subtotal` and extracts the existing rounding helper; the new regression test fails before the fix and passes after it, existing totals stay unchanged, and the reviewer can see both the defect correction and the small local cleanup in one focused diff.

**Anti-pattern / failure mode.** Using the rule to justify a broad rewrite, formatting untouched modules, or changing behavior without a test. Review signal: a one-line defect fix becomes a multi-module refactor, or cleanup repeatedly lands without the delivery that motivated it.

**Related.** [Continuous Refactoring](#86-continuous-refactoring), [Small Batch](#87-small-batch-principle), [Vertical Slice](../architecture/application/vertical-slice.md) for small end-to-end changes.

## 86. Continuous Refactoring

**Definition.** Improve internal structure in frequent, verified steps while preserving observable behavior, rather than deferring structural change to a large rewrite.

**Rationale.** Small transformations keep a working baseline available and make regressions attributable to a specific step. Tests and review provide feedback after each transformation; a big-bang refactor combines many unverified decisions and blocks feature delivery.

**Example.** Before, tax rules were duplicated across checkout and a proposed month-long rewrite had no releasable intermediate state. After adding characterization tests for current totals, the team extracts one tax calculator in the feature PR that needs a new rule; all original totals remain identical, the new rule has one implementation point, and each commit remains deployable.

**Anti-pattern / failure mode.** Renaming behavior changes as refactoring, polishing code with no delivery constraint, or deleting tests because the old structure was awkward. Review signal: long-lived refactor branches, large diffs whose outputs cannot be compared, or repeated red builds between structural steps.

**Related.** [Boy Scout Rule](#85-boy-scout-rule), [Small Batch](#87-small-batch-principle), [Template Method](../patterns/behavioral/template-method.md) for stabilizing a repeated algorithm skeleton.

## 87. Small Batch Principle

**Definition.** Deliver independently verifiable increments that limit the amount of unreviewed, untested, and undeployed work at any one time.

**Rationale.** Batch size multiplies review latency, merge conflict surface, and rollback uncertainty. Small increments shorten the path from decision to production evidence, so a failed check identifies a narrow cause and disables or reverts less delivered value.

**Example.** Before, a 2,000-line checkout branch combined schema, pricing, and UI changes and failed deployment with no clear culprit. After splitting it into a compatible migration, a disabled pricing path, and a flag-controlled UI rollout, each change passes review and deploys independently; a failing pricing check stops only that increment while the already-deployed migration remains compatible and the UI stays off.

**Anti-pattern / failure mode.** Creating many nominal PRs that only work when merged together, leaving feature flags and compatibility shims forever, or splitting without independent tests. Review signal: review queues grow with branch age and one deployment contains many unrelated failure modes.

**Related.** [Feedback Loop](#88-feedback-loop-principle), [Continuous Integration](testing.md#76-continuous-integration-principle), [Modular Monolith](../architecture/system/modular-monolith.md) for a small end-to-end change within one deployable.

## 88. Feedback Loop Principle

**Definition.** Minimize the time from a development decision to trustworthy evidence about its correctness, usability, and production effect.

**Rationale.** Fast evidence arrives while the author still has the relevant context and before dependent work builds on a mistake. A loop is useful only when its signal is trusted: fast but flaky tests or ignored alerts merely accelerate noise.

**Example.** Before, an invalid API schema was discovered by a nightly suite, after two more features had adopted it. After adding a focused local contract test and a five-minute CI check with a preview deployment, the author sees the incompatibility within minutes, corrects one schema change, and receives reviewer feedback on the same coherent increment rather than reconstructing a day-old decision.

**Anti-pattern / failure mode.** Measuring only test execution speed while reviews and releases wait for days, or retrying flaky checks until they pass. Review signal: lead time from commit to trusted result is unmeasured, and developers context-switch before learning whether their change worked.

**Related.** [Small Batch](#87-small-batch-principle), [Automation First](#89-automation-first), [Observer](../patterns/behavioral/observer.md) for propagating observable events to interested parties.

## 89. Automation First

**Definition.** Encode repetitive, error-prone delivery and operational checks as versioned, repeatable automation, while retaining review and explicit controls for risky irreversible actions.

**Rationale.** A manual runbook depends on memory and local environment differences. A pipeline performs the same ordered checks on the same revision, records evidence, and gives every change a repeatable path to feedback and release.

**Example.** Before, operators occasionally deployed application code before its required migration, producing runtime errors that depended on who followed the checklist. After CI builds one immutable artifact, runs tests and migration validation, and records the approved deployment revision, every environment receives the same sequence; a failed validation stops deployment and identifies the rejected revision instead of yielding a partial manual release.

**Anti-pattern / failure mode.** Automating an unsafe destructive step without approval or recovery, keeping credentials in scripts, or maintaining a parallel manual path that bypasses checks. Review signal: releases differ by operator or workstation and their evidence cannot be reconstructed.

**Related.** [Feedback Loop](#88-feedback-loop-principle), [Continuous Integration](testing.md#76-continuous-integration-principle), [Builder](../patterns/creational/builder.md) for controlled step-by-step construction.

## 90. Single Source of Truth (SSOT)

**Definition.** Assign one authoritative owner for each fact or decision; other representations must be explicit references or derived copies with known lineage and freshness.

**Rationale.** Independently writable copies eventually disagree and leave users and services choosing by circumstance. Ownership defines where updates commit and which answer is authoritative, while derived views can still serve scale or locality when their synchronization semantics are explicit.

**Example.** Before, profile and billing each stored a writable email, so an address change produced receipts at the old address depending on update order. After making the profile service authoritative, billing references the user ID and reads the owner or a versioned, non-authoritative projection; the write commits only in profile, read-your-writes uses that owner, and a stale projection is identifiable rather than competing as a second source.

**Anti-pattern / failure mode.** Declaring one source while allowing direct writes to replicas, or banning useful caches instead of defining their freshness. Review signal: reconciliation jobs decide which independently edited value “wins,” and no owner or version explains the choice.

**Related.** [DRY](general-design.md#6-dry-dont-repeat-yourself), [Event Sourcing](distributed-systems.md#51-event-sourcing-principle), canonical [CQRS & Event Sourcing](../architecture/system/cqrs-event-sourcing.md) for authoritative writes and derived views.

## 91. You Build It, You Run It

**Definition.** Give the team that changes a service responsibility and authority for its production health, operability, and operational learning.

**Rationale.** A hard handoff separates design decisions from their operational consequences. Shared ownership closes that loop: recurring incidents inform implementation priorities, and the people changing the system also improve alerts, runbooks, deployment safety, and recovery.

**Example.** Before, developers handed releases to operations and repeatedly shipped unbounded work queues; incident tickets moved between teams without changing the design. After the owning team took on-call with deployment authority, a queue-growth page led it to add bounded admission and a saturation alert in the next release; the same overload then produced explicit rejections instead of an out-of-memory restart, and the team observed that recovery in its own dashboard.

**Anti-pattern / failure mode.** Assigning 24/7 pages without staffing, deployment authority, or time to fix causes, or using ownership to justify heroics. Review signal: alerts route to people who cannot change the service and recurring incidents produce no owned remediation.

**Related.** [Feedback Loop](#88-feedback-loop-principle), [Evolutionary Architecture](#92-evolutionary-architecture), [Single Writer](distributed-systems.md#46-single-writer-principle) for explicit ownership of state changes.

## 92. Evolutionary Architecture

**Definition.** Structure systems and feedback mechanisms so important architectural qualities can change incrementally, using reversible decisions and automated fitness functions where their cost is justified.

**Rationale.** Requirements and scale change after initial design. Fitness functions make selected constraints observable on every change, while incremental boundaries let teams replace one part without freezing delivery for a system-wide redesign.

**Example.** Before, domain modules imported database infrastructure, so replacing persistence required editing every business rule. After introducing a domain-facing port and a CI fitness check that rejects domain-to-infrastructure imports, an attempted direct repository import fails before merge; the team migrates one bounded module at a time, and passing checks show that new work preserves the dependency rule while old modules move incrementally.

**Anti-pattern / failure mode.** Treating every decision as reversible, adding abstraction without an expected change, or writing fitness checks whose violations are routinely ignored. Review signal: architectural rules exist only in slide decks and each requirement forces unrelated rewrites.

**Related.** [Separation of Architecture and Implementation](architecture.md#21-separation-of-architecture-and-implementation), [Small Batch](#87-small-batch-principle), [Continuous Integration](testing.md#76-continuous-integration-principle).
