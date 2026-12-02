# Chain of Responsibility

## Intent

Give a request to a linked sequence of handlers, each of which can produce an outcome or pass the request to its successor. The sender depends on the chain entry point rather than choosing the eventual receiver itself.

## Motivation

A help desk receives a severity-2 ticket that level 1 may resolve, escalate to level 2, or reject as invalid. If the ticket form contains a branch for every severity and team, a staffing change forces edits and retesting in the form even though submission has not changed. The immediate consequence is routing knowledge duplicated between the form and the support organization.

Chain of Responsibility moves that routing knowledge into the handlers and their successor links. The form submits only to level 1; each level applies its own acceptance rule and either returns a result or forwards the same ticket. Reordering teams or adding a specialist therefore changes chain assembly, while the sender still observes one explicit resolution or an unhandled result.

## Structure

**How to read this diagram:** the ticket form knows only the handler contract and the head of the assembled chain. Concrete handlers share that contract, while the successor arrows show the only routing path; the terminal policy makes exhaustion visible.

```mermaid
flowchart LR
  Form["Ticket form<br/>client"] -->|submits to chain head| Handler["Handler<br/>handle ticket contract"]
  L1["Level1Handler<br/>concrete handler"] -->|implements| Handler
  L2["Level2Handler<br/>concrete handler"] -->|implements| Handler
  Manager["ManagerHandler<br/>concrete handler"] -->|implements| Handler
  L1 -->|declines then forwards| L2
  L2 -->|declines then forwards| Manager
  Manager -->|no willing successor| Terminal["TerminalPolicy<br/>explicit unhandled outcome"]
```

- **Ticket form (client)** — supplies the request and receives a typed outcome without selecting a concrete support level.
- **Handler** — defines the request, result, and forwarding contract shared by every link.
- **Level1Handler, Level2Handler, and ManagerHandler** — decide locally whether to resolve, reject, or forward; they do not rebuild the chain while processing it.
- **Successor links and chain assembly** — establish order outside the sender so routing can change independently.
- **TerminalPolicy** — guarantees that reaching the end produces an explicit outcome instead of an accidental null or implicit acceptance.

## Consequences

- **Benefit:** the sender is insulated from receiver selection, so handlers can be added or reordered without changing submission code.
- **Benefit:** each decision is locally testable, and a request context can carry findings forward instead of forcing later handlers to repeat work.
- **Cost:** the receiver is not obvious from the call site; tracing requires handler names, checkpoints, and final outcomes rather than a single direct stack frame.
- **Boundary condition:** the design needs a defined tail and outcome contract. A chain that can silently exhaust, mutate its links mid-request, or confuse forwarding with acceptance loses the accountability it was meant to provide.

## Basic Recap

The stable operation is submitting a request to one entry point; the variable decision is which participant will respond. Each handler contributes a local accept, reject, or forward decision, and the assembled links determine where an unanswered request goes next. This differs from Strategy, where selection produces one algorithm before execution, rather than discovering a willing receiver during the walk. Always make exhaustion and side-effect behavior part of the contract.

## Complex Scenario

A publishing platform moderates posts through malformed-input, spam, privacy, legal-hold, and final-acceptance handlers. A handler may reject the submission, annotate its findings and forward it, or escalate it for human review. Editorial staff assemble different chains for comments and long-form articles without adding moderation rules to the upload endpoint. Checkpoints keyed by submission and handler make completed work recoverable, while each handler declares whether a provider failure is fail-open or fail-closed.

**Scenario handoff:** the ticket form becomes `UploadEndpoint`, severity-specific support handlers become moderation handlers, and the ticket becomes a `ModerationContext` containing a submission ID, content, and accumulated findings. `ManagerHandler` corresponds to the legal escalation point, while `TerminalPolicy` now protects publication: falling off the end must never mean publish. The constraint that changes is risk—forwarding can enrich a request, but mandatory screening and final acceptance must remain ordered.

### Worked accept, reject, and unhandled trace

Start with `post-17`, whose body is `hello, email me at a@example.test`. Spam is clear and no legal hold exists, so privacy adds a redaction finding before acceptance. The alternatives use `post-18` containing `spam` and `post-19` submitted to a chain with no `AcceptHandler`.

**How to read this diagram:** each alternative is a separate submission. Rightward calls show forwarding with the accumulated context, return arrows show the terminal result, and the final alternative shows why exhaustion needs its own outcome.

```mermaid
sequenceDiagram
  autonumber
  participant U as UploadEndpoint
  participant M as MalformedHandler
  participant S as SpamHandler
  participant P as PrivacyHandler
  participant L as LegalHandler
  participant A as AcceptHandler
  participant T as TerminalPolicy

  alt Clean post-17
    U->>M: submit(post-17, hello with email)
    M->>S: forward(valid content)
    S->>P: forward(spam=clear)
    P->>L: forward(privacy=redacted)
    L->>A: forward(legal=clear)
    A-->>U: Accepted(post-17, findings)
  else Spam post-18
    U->>M: submit(post-18, spam)
    M->>S: forward(valid content)
    S-->>U: Rejected(post-18, spam detected)
  else No accepting tail for post-19
    U->>M: submit(post-19, ordinary text)
    M->>S: forward(valid content)
    S->>P: forward(spam=clear)
    P->>L: forward(privacy=redacted)
    L->>T: forward(legal=clear)
    T-->>U: Unhandled(post-19, last=LegalHandler)
  end
```

### Walkthrough and observable outcome

1. `UploadEndpoint` submits `post-17` to `MalformedHandler` and does not choose `AcceptHandler` itself.
2. Malformed validation accepts the nonempty body and forwards it. Spam records `clear` and forwards rather than claiming final acceptance.
3. Privacy appends `redacted`, legal appends `clear`, and `AcceptHandler` alone returns `Accepted` with the findings. The observable result is an accepted post with evidence of the path taken.
4. For `post-18`, `SpamHandler` stops the walk and returns `Rejected`; privacy, legal, and acceptance never run.
5. For `post-19`, every available handler declines final ownership. `TerminalPolicy` returns `Unhandled` with the last handler, not `Accepted` and not an empty result.

### Edge cases

- **Ordering:** privacy redaction after spam analysis may be deliberate, but placing acceptance before legal escalation can publish held content. Validate chain order and expose it in traces.
- **Retries:** re-entering after a transient model failure must reuse completed checkpoints by submission and handler, or duplicate audit events and paid checks can occur.
- **Partial failure:** an optional spam provider may fail open while mandatory legal screening fails closed. Record the degraded decision instead of applying one unstated chain-wide default.
- **Malformed input and exhaustion:** an empty body should produce `Rejected` immediately, while a valid request with no willing handler should produce `Unhandled`; these are different operational outcomes.

**Sketch** (illustrative pseudocode, not runnable):

```text
UploadEndpoint.submit(post, chain):
    context = ModerationContext(post.id, post.body, findings = {})
    return chain.first.handle(context)  # Accepted, Rejected, NeedsReview, or Unhandled

Handler.handle(context):
    checkpoint = journal.completed(context.submissionId, this.name)
    if checkpoint is missing:
        checkpoint = this.evaluate(context)
        journal.recordOnce(context.submissionId, this.name, checkpoint)

    if checkpoint is Rejected or NeedsReview:
        return checkpoint
    if nextHandler exists:
        return nextHandler.handle(context)
    return TerminalPolicy.unhandled(context.submissionId, this.name)
```

## When to Use / When Not to Use

Use when:
- Several receivers may accept, reject, or enrich a request, and the eventual receiver depends on runtime content rather than a fixed caller choice.
- Handler order or membership changes across request types or deployments, and that assembly deserves a separate configuration boundary.
- A typed terminal outcome and per-handler tracing can make delegation and exhaustion auditable.

Avoid when:
- One receiver is already known; a direct call preserves locality and avoids an unnecessary walk.
- A single algorithm must be selected before execution; Strategy makes that selection explicit without trying multiple receivers.
- Every request must reach one guaranteed recipient with no intermediate decisions; direct routing or a Mediator provides clearer accountability.

## Examples

Links to runnable code (same moderation scenario, four languages):

- `examples/elixir/chain-of-responsibility/`
- `examples/dart/chain-of-responsibility/`
- `examples/go/chain-of-responsibility/`
- `examples/rust/chain-of-responsibility/`

Expected outcome: all four programs report a clean accepted submission, handler ordering, retry-checkpoint guidance, per-handler failure policy, and the requirement for a typed unhandled outcome. Dart, Go, and Rust also execute spam rejection or legal-review alternatives, and Rust executes malformed-input rejection; Elixir's shorter trace prints those policy checkpoints instead. Output wording and line counts vary, so the behavioral checkpoints—not a shared five-line trace—are the contract.

Rendered output and source: [Example Gallery](../../examples/gallery.md#chain-of-responsibility).

## Anti-pattern / Failure Mode

- **Misuse:** a mutable chain silently drops requests that no handler claims.
- **Review signal:** execution logs show neither a final outcome nor the last completed handler.

Expanded review should look for null-as-decline results, missing terminal policies, successor links changed during a request, and business side effects performed before a checkpoint is durable. A fixed routing table wrapped in many links is also needless indirection if the caller could use a direct registry. Test empty and exhausted chains, every reject branch, mandatory-before-accept ordering, and retry recovery after each side effect. Metrics should distinguish rejected, unhandled, and degraded-forwarded requests; otherwise operational dashboards can hide publication gaps behind an apparently successful return.

## Related

- [Command](command.md) — Chain forwards one request between possible handlers; Command packages a request so it can be stored and executed later.
- [Mediator](mediator.md) — Chain discovers an outcome along successor links; Mediator centrally routes collaboration among colleagues.
- [Strategy](strategy.md) — Strategy selects one variant up front rather than letting handlers decline in sequence.
- [Complete Mediation](../../principles/security.md#65-complete-mediation) — reinforces why mandatory checks cannot be bypassed by chain ordering or exhaustion.

## Exercise

1. In one runnable example, insert a privacy handler before final acceptance and submit a clean post containing an email address. Verify that the outcome includes redaction evidence, then submit spam and prove that neither privacy nor acceptance runs.
2. Remove the accepting tail and submit a valid post. Require an observable `Unhandled` result naming the last handler, then retry a completed submission and show that its audit checkpoints are not duplicated. Compare this with the introductory help desk by routing severity 3 to the manager and severity 9 to the same terminal policy.

## Self-check

- A handler records a finding and invokes its successor. Has it accepted the request? <details><summary>Answer</summary>Not necessarily. Enrichment and forwarding are different from final acceptance, so the result contract must identify which handler produced the terminal outcome.</details>
- Why is implicit acceptance at the tail especially dangerous for moderation? <details><summary>Answer</summary>A configuration mistake would bypass mandatory review and publish content. An explicit unhandled outcome makes the failure visible and prevents exhaustion from becoming a policy decision.</details>
- When would Strategy be simpler than this chain? <details><summary>Answer</summary>When the caller or composition root can select exactly one algorithm before execution and no sequence of handlers needs to decline or enrich the request.</details>
