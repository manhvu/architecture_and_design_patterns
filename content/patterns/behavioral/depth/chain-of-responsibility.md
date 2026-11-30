# Chain of Responsibility — Depth

> Main page: [chain-of-responsibility](../chain-of-responsibility.md).

## Basic Recap

Chain of Responsibility passes a request along a sequence of handlers, allowing
one to handle it, transform it, or forward it. The sender knows the entry point
rather than the eventual handler, and the chain can be assembled for a context.
Handlers share a contract but retain independent decisions. The design needs a
clear termination rule and a defined outcome when nobody accepts the request.

## Complex Scenario

A content publishing platform runs submitted posts through moderation handlers
for malformed input, spam scoring, privacy checks, legal holds, and final
acceptance. Each handler can reject, annotate and forward, or escalate for human
review. Editorial teams configure different chains for comments and long-form
articles without teaching the upload endpoint about every rule. The request
carries a submission identifier and collected findings so later handlers can
make decisions without repeating earlier work.

**Edge cases**

- **Ordering:** Running privacy redaction after spam analysis may be intentional,
  but reversing legal escalation and acceptance could publish held content;
  chain order must be validated and visible.
- **Retries:** Re-entering the chain after a transient model failure must not
  duplicate audit events or charge twice for completed external checks.
- **Partial failure:** If an optional spam provider is unavailable but legal
  screening is mandatory, each handler needs an explicit fail-open or fail-closed
  policy rather than one chain-wide guess.

An unhandled or exhausted chain should return a typed outcome, not silently
accept the content by falling off the end.

**Sketch** (illustrative pseudocode, not runnable):

```text
ModerationChain.submit(post):
    context = ModerationContext(post, findings = {})
    outcome = firstHandler.handle(context)
    return outcome  # Accepted, Rejected, or NeedsReview; never implicit null

Handler.handle(context):
    checkpoint = journal.completed(context.submissionId, this.name)
    if not checkpoint:
        checkpoint = this.evaluate(context)
        journal.record(context.submissionId, this.name, checkpoint)
    return route(checkpoint, nextHandler, terminalPolicy)
```

## Anti-Pattern / Failure Modes

- **Misuse symptom:** A fixed routing table is turned into a long mutable chain,
  and developers must debug every handler to discover why a request disappeared.
  Handlers that both perform business side effects and secretly rebuild their
  successors make behavior depend on invocation history.
- **Review signal:** Look for handlers returning null when they decline, missing
  terminal handlers, runtime link mutation, and no tests for exhausted chains.
  Dashboards should expose the last completed handler and final outcome; a spike
  in requests with neither indicates that flexibility has removed accountability.