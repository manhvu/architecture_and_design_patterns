# Facade — Depth

> Main page: [facade](../facade.md).

## Basic Recap

Facade offers a focused entry point to a set of subsystem operations. It captures
a common coordination sequence so clients do not need to know every collaborator
or low-level detail. The subsystems remain available for specialized use, and the
facade does not have to hide them completely. Its purpose is a simpler boundary
for a recurring task, not universal ownership of all application behavior.

## Complex Scenario

A customer account service provides an `AccountClosure` facade for a support
workflow. Closing an account involves identity sessions, active subscriptions,
ledger holds, data-export eligibility, and an audit record. Support code calls
one operation and receives a structured closure status instead of coordinating
five APIs. The facade establishes the required sequence and translates subsystem
results into a consistent decision about what still needs attention.

**Edge cases**

- **Partial failure:** Subscriptions may be cancelled before the ledger rejects
  closure; the result must record completed work and required compensation rather
  than pretending the whole operation rolled back.
- **Retries:** A repeated request should use the same closure key so session
  revocation and cancellation are resumed or safely recognized as already done.
- **Concurrency:** Two support agents closing one account need a version check or
  per-account lock to prevent contradictory decisions based on stale balances.

A distributed facade coordinates progress; it is not automatically a transaction.
A durable workflow may be needed when closure must survive process restarts.

**Sketch** (illustrative pseudocode, not runnable):

```text
AccountClosure.close(accountId, requestKey):
    progress = closureJournal.beginOrResume(accountId, requestKey)
    assertAccountVersionUnchanged(progress)

    progress.runStep(revokeSessions)
    progress.runStep(cancelSubscriptions)
    ledgerDecision = progress.runStep(releaseEligibleHolds)

    if ledgerDecision.blocked:
        return ClosureBlocked(progress.completedSteps, ledgerDecision)

    progress.runStep(writeAuditRecord)
    return ClosureCompleted(progress.id)
```

## Anti-Pattern / Failure Modes

- **Misuse symptom:** Every subsystem call and every business rule migrates into
  one facade until it becomes a god service with hundreds of dependencies.
  Callers then bypass it unpredictably because its broad contract no longer
  matches any focused task.
- **Review signal:** Watch for unrelated methods sharing one facade, constructor
  lists that continually grow, and tests requiring the entire subsystem graph
  for a simple branch. Closure dashboards that report only success or failure,
  with no durable step progress, reveal that the friendly API is concealing
  partial completion rather than managing it.