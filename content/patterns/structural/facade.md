# Facade

## Intent

Provide one focused entry point that coordinates a recurring sequence of subsystem operations, so callers can complete a common task without learning each component's API and ordering rules. The facade owns coordination; subsystem components retain their specialized behavior.

## Motivation

Movie night needs three gadgets driven in order: dim the lights, lower the screen, then play picture with sound. Every viewer who drives the projector, screen, and speakers directly must remember the order and each device's quirks, and a missed step leaves a dark screen or silent film. A `HomeTheater` facade exposes `start_movie`, which performs the dim-lower-play sequence and reports the result. The living room now behaves like one machine for the common case, while unusual setups can still use the devices directly.

## Structure

**How to read this diagram:** the client calls the facade's task-level operation rather than depending on every subsystem component. The facade knows the allowed sequence and delegates each specialized step; it does not need to hide direct subsystem access for advanced callers.

```mermaid
flowchart LR
  Viewer["Viewer<br/>client"] -->|start_movie| Theater["HomeTheater<br/>facade coordinator"]
  Theater -->|dim first| Lights["Lights<br/>subsystem component"]
  Theater -->|lower second| Screen["Screen<br/>subsystem component"]
  Theater -->|play picture third| Projector["Projector<br/>subsystem component"]
  Theater -->|enable audio with playback| Sound["Sound<br/>subsystem component"]
```

- **Client (`Viewer`)** — requests a complete task and receives a coherent result without owning device ordering.
- **Facade (`HomeTheater`)** — is the focused coordinator that maps `start_movie` to the recurring subsystem sequence.
- **Subsystem components (`Lights`, `Screen`, `Projector`, `Sound`)** — perform their own device operations and can remain available for specialized use.
- **Caller boundary** — keeps common-case dependencies narrow; it is not a requirement that every subsystem type become private or inaccessible.

## Consequences

- **Benefit:** the common path becomes one memorable call, and subsystem order and result interpretation live in one place rather than being copied by every caller.
- **Cost:** the facade can conceal useful advanced operations and adds another API whose lifecycle and failure semantics must be maintained.
- **Boundary:** coordinating several calls does not make them transactional; partial completion, retries, and concurrent calls still require explicit progress and consistency policies.

## Basic Recap

Facade turns a recurring subsystem choreography into a task-level API. Callers depend on the job they want done, while the facade decides the normal sequence and summarizes what happened. Adapter solves a different problem: it translates one existing component to an incompatible target contract rather than simplifying many calls. Proxy preserves a subject interface to control access or defer work. If most callers need custom orderings, exposing the subsystem directly or offering a small workflow builder is more useful than adding a facade full of pass-through knobs.

## Complex Scenario

A customer account service provides an `AccountClosure` facade for a support workflow. Closing an account involves identity sessions, active subscriptions, ledger holds, data-export eligibility, and an audit record. Support code calls one operation and receives a structured closure status instead of coordinating five APIs. The facade establishes the required sequence and translates subsystem results into a consistent decision about what completed and what still needs attention.

**Scenario handoff:** `Viewer` corresponds to `SupportConsole` (the client), `HomeTheater` to `AccountClosure` (the facade coordinator), and the theater devices to `SessionService`, `SubscriptionService`, `LedgerService`, `ExportService`, and `AuditService` (the subsystem components). The constraint changes from a local deterministic sequence to distributed partial completion: earlier steps can remain committed after a later step blocks, so one friendly call needs durable progress and explicit outcomes.

### Worked closure and blocked-ledger trace

Start with account `acct-42`, closure key `close-7`, expected account version `4`, and an existing journal. In the main trace the version is current, sessions and subscriptions complete, but the ledger reports an unresolved hold. The observable result is `ClosureBlocked`, not a claim that the earlier work rolled back.

**How to read this diagram:** one support request enters the facade, which resumes progress before invoking subsystem components in order. The alternatives reject stale work before side effects or stop at the ledger with completed steps visible; the success path continues through export eligibility and audit.

```mermaid
sequenceDiagram
  autonumber
  participant S as SupportConsole<br/>client
  participant F as AccountClosure<br/>facade
  participant J as ClosureJournal
  participant Q as SessionService<br/>subsystem
  participant B as SubscriptionService<br/>subsystem
  participant L as LedgerService<br/>subsystem
  participant E as ExportService<br/>subsystem
  participant A as AuditService<br/>subsystem

  S->>F: close(account=acct-42, key=close-7, version=4)
  F->>J: beginOrResume(acct-42, close-7)
  J-->>F: progress and expected version
  alt Account version is stale
    F-->>S: ClosureConflict with no subsystem calls
  else Account version is current
    F->>Q: revokeSessions(acct-42, close-7)
    Q-->>F: revoked
    F->>B: cancelSubscriptions(acct-42, close-7)
    B-->>F: canceled
    F->>L: releaseEligibleHolds(acct-42)
    alt Ledger blocks closure
      L-->>F: blocked with hold remaining
      F-->>S: ClosureBlocked completed=[sessions, subscriptions] compensation required
    else Ledger releases holds
      L-->>F: released
      F->>E: checkEligibility(acct-42)
      E-->>F: eligible
      F->>A: writeAudit(acct-42, close-7)
      A-->>F: audit receipt
      F-->>S: ClosureCompleted(close-7)
    end
  end
```

1. `SupportConsole` supplies one account, idempotency key, and expected version. The facade begins or resumes journal progress before doing subsystem work.
2. A stale version returns `ClosureConflict` before session revocation, avoiding decisions based on an old account state.
3. With a current version, the facade revokes sessions and cancels subscriptions in order. The blocked ledger then returns `ClosureBlocked` with those completed steps and required compensation; export eligibility and audit are not claimed.
4. If the ledger releases its holds, the facade checks export eligibility, writes the audit record, and returns `ClosureCompleted(close-7)`. A later retry uses the same key to resume or recognize completed steps rather than blindly repeating all side effects.

### Edge cases

- **Partial failure:** Subscriptions may be canceled before the ledger rejects closure; the result must record completed work and required compensation rather than pretending the whole operation rolled back.
- **Retries:** A repeated request should use the same closure key so session revocation and cancellation are resumed or safely recognized as already done.
- **Concurrency:** Two support agents closing one account need a version check or per-account lock to prevent contradictory decisions based on stale balances.
- **Durability:** A distributed facade coordinates progress; it is not automatically a transaction. A durable workflow is needed when closure must survive process restarts.

**Sketch** (illustrative pseudocode, not runnable):

```text
AccountClosure.close(accountId, requestKey, expectedVersion):
    progress = closureJournal.beginOrResume(accountId, requestKey)
    assertAccountVersionUnchanged(progress, expectedVersion)

    progress.runStep(revokeSessions)
    progress.runStep(cancelSubscriptions)
    ledgerDecision = progress.runStep(releaseEligibleHolds)

    if ledgerDecision.blocked:
        return ClosureBlocked(
            progress.completedSteps,
            compensation = ledgerDecision.requiredAction
        )

    progress.runStep(checkExportEligibility)
    progress.runStep(writeAuditRecord)
    return ClosureCompleted(progress.id)
```

## When to Use / When Not to Use

Use when:

- One routine sequence covers most callers and subsystem order or result interpretation is easy to get wrong.
- A stable task-level entry point can shield callers while subsystem components evolve underneath it.
- The facade exposes progress and failure outcomes honestly, using a journal or durable workflow when needed.

Avoid when:

- Callers mostly need custom orders or fine-grained control; direct subsystem APIs or a small workflow builder will be clearer than a facade they bypass.
- The simplification grows until it mirrors every subsystem knob or owns unrelated business capabilities; split the API by task instead of creating a god object.
- Only one component's method shape is incompatible; use Adapter. If the contract already matches and access control or lazy cost is the issue, use Proxy.

## Examples

Links to runnable code (same account-closure scenario, four languages):

- `examples/elixir/facade/`
- `examples/dart/facade/`
- `examples/go/facade/`
- `examples/rust/facade/`

Expected outcome: each implementation prints a completed closure, repeated use of the same closure key, a blocked or partial-closure outcome with completed-step or compensation guidance, and stale-version rejection. Rust includes export eligibility in its successful trace; other languages use shorter progress representations. Retry depth and idempotency are simplified in these examples, and output wording and line counts vary.

Rendered output and source: [Example Gallery](../../examples/gallery.md#facade).

## Anti-pattern / Failure Mode

- **Misuse:** growing every subsystem method and unrelated rule into one facade until it becomes a god object.
- **Review signal:** callers routinely bypass the facade, while its constructor and tests require the entire subsystem graph for simple branches.

The more subtle failure is **a friendly response that conceals committed partial work**. Returning only `failed` after sessions and subscriptions change leaves support unable to compensate or resume safely. Likewise, an in-memory `beginOrResume` call does not provide restart durability, and repeated calls without a stable key can duplicate side effects. Review step-level progress, stable idempotency identities, stale-version rejection, and the exact meaning of blocked versus completed. Keep the facade focused on one recurring task; move unrelated operations and policies to their own services rather than letting convenience erase ownership boundaries.

## Related

- [Adapter](adapter.md) — Facade simplifies a multi-component routine; Adapter translates one incompatible component contract.
- [Mediator](../behavioral/mediator.md) — Facade offers a client-facing task entry point; Mediator centralizes interactions among peer objects that would otherwise reference one another.
- [API Consistency](../../principles/api.md#82-api-consistency-principle) — a facade needs consistent result and failure semantics across its focused operations.

## Exercise

1. Add `shut_down` to the home-theater example, reversing the sequence: stop playback, raise the screen, then brighten the lights. Callers must still use one call, and `start_movie` ordering must remain unchanged. Test a failed screen operation so later steps are not falsely reported as complete.
2. Extend one runnable account-closure example with a ledger block after subscriptions complete. Assert that the result names completed steps and compensation, export and audit do not run, and retrying `close-7` resumes rather than duplicating earlier work. Then submit a stale version and verify that no subsystem is called.

## Self-check

- Why is `ClosureFailed` an insufficient result after the ledger blocks? <details><summary>Answer</summary>Sessions and subscriptions may already be committed. The caller needs completed steps, the blocking reason, and compensation or resume guidance to act safely.</details>
- When is direct subsystem access better than adding another facade option? <details><summary>Answer</summary>When callers need custom sequences or fine control that the recurring task does not cover. Adding every knob recreates subsystem complexity inside the facade and encourages inconsistent bypasses.</details>
- Does journaling every completed step make the facade a distributed transaction? <details><summary>Answer</summary>No. A journal supports recovery and observability, but it does not roll back independent subsystem commits. Version checks, idempotency, compensation, and durable execution still need explicit design.</details>
