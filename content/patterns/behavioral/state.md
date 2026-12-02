# State

## Intent

Let an object's behavior vary with its lifecycle by delegating each event to its current state, which returns an explicit transition, rejection, or idempotent result.

## Motivation

A music player treats the same Play press differently when Stopped and Paused, while Pause is invalid when Stopped. If `Player` combines `isPlaying`, `isPaused`, and track flags in every button method, a new Buffering state forces edits across all methods and contradictory flags can select impossible behavior. State gives each lifecycle position one event-handling contract and makes the active state the only variant `Player` delegates to. The player keeps its workflow and shared track data, while valid transitions and invalid-event outcomes become explicit.

## Structure

**How to read this diagram:** the caller sends the same event API to `Player`; the context delegates to the current `PlayerState`, and only the selected concrete state decides behavior and the requested next state.

```mermaid
flowchart LR
  Caller["UI button<br/>caller"] -->|press event| Player["Player<br/>context"]
  Player -->|delegates to current state| Contract["PlayerState<br/>state contract"]
  Stopped["Stopped<br/>concrete state"] -->|implements| Contract
  Playing["Playing<br/>concrete state"] -->|implements| Contract
  Paused["Paused<br/>concrete state"] -->|implements| Contract
  Contract -->|returns action and next state| Player
```

- **Caller (`UI button`)** — reports an event without choosing a concrete state or writing transition conditionals.
- **Context (`Player`)** — owns shared data and the current state reference, delegates events, and commits the returned transition.
- **State contract (`PlayerState`)** — defines event input plus action, next-state, rejection, and duplicate-result semantics.
- **Concrete states (`Stopped`, `Playing`, `Paused`)** — implement only behavior valid in that lifecycle position and request transitions rather than exposing ad hoc status flags.

## Consequences

- **Benefit:** event rules live beside the state in which they apply, so adding a lifecycle position changes one participant and the transition map instead of spreading status branches through every method.
- **Cost:** many small state units and distributed transition rules can obscure the whole lifecycle; a reviewed state diagram or table is necessary as the machine grows.
- **Boundary condition:** in-memory state changes do not automatically make infrastructure actions atomic or idempotent. Persistent contexts need versioned transition commits, and external effects need durable action keys tied to those commits.

## Basic Recap

State replaces scattered “what status am I in?” branches with a context that asks its current state to interpret an event. A successful decision changes both behavior and future event handling; an invalid, duplicate, or stale event leaves the committed lifecycle untouched. The full transition map still needs one reviewable explanation even when implementations distribute decisions across state objects. Strategy is the neighbor for caller-selected peer algorithms, whereas State models transitions driven by the object's own lifecycle.

## Complex Scenario

A deployment controller moves through `Draft`, `AwaitingApproval`, `Executing`, `Completed`, `Failed`, and `RollingBack`. Approval is meaningful only while awaiting approval, retry is allowed only under a failure policy, and cancellation has different effects before and after execution begins. Each state handles controller events and returns explicit transitions plus actions. The controller persists its state and version so other services observe one coherent lifecycle.

**Scenario handoff:** `Player` becomes `DeploymentController`, `PlayerState` becomes `DeploymentState`, and `Stopped`, `Playing`, and `Paused` become the six deployment states. The introductory button press becomes a versioned API or worker event. The constraint that changes is consistency: a transition and its infrastructure action must survive concurrency, retries, and delayed delivery without claiming impossible lifecycle movement.

### Worked lifecycle and event-classification view

Start with `dep-7` in `AwaitingApproval` at version `4`. The concrete input is `Approve(eventId=approval-91, actor=approver, expectedVersion=4)`; later, that approval is retried, execution is cancelled, and a delayed worker event from version `5` arrives.

**How to read this state diagram:** arrows between different states are committed lifecycle transitions. Self-loops are observable non-transitions for invalid, duplicate, or stale input; they do not increment the version or repeat actions.

```mermaid
stateDiagram-v2
  [*] --> Draft
  Draft --> AwaitingApproval: submit
  Draft --> Draft: invalid event rejected
  AwaitingApproval --> Executing: approve at current version
  AwaitingApproval --> Draft: cancel before execution
  AwaitingApproval --> AwaitingApproval: stale version rejected
  Executing --> Completed: complete once
  Executing --> Failed: execution failed
  Executing --> RollingBack: cancel after execution
  Executing --> Executing: duplicate approval ignored
  Failed --> Executing: retry when policy allows
  Failed --> RollingBack: rollback selected
  RollingBack --> RollingBack: stale worker_started rejected
  Completed --> Completed: duplicate completion ignored
  Completed --> Completed: invalid cancel rejected
```

1. `AwaitingApproval` accepts `approval-91` at expected version `4`. The controller atomically commits `Executing` at version `5` and appends `StartWorkerOnce(actionKey=start-dep-7-v5)` to its outbox.
2. A retry carrying `approval-91` is recognized as already handled. The result is `duplicate ignored`: state remains `Executing`, version remains `5`, and no second worker action is emitted.
3. `Cancel(expectedVersion=5)` now has execution-side semantics, so it commits `RollingBack` at version `6` with `CancelWork(actionKey=cancel-dep-7-v6)` rather than returning to `Draft`.
4. A delayed `worker_started` event associated with version `5` is stale in `RollingBack`. It is recorded or rejected according to policy, but cannot resurrect `Executing` or emit another start action.
5. A `complete` event in `RollingBack` is invalid rather than merely old. The observable result is a rejection with current state `RollingBack` and version `6`, while the two committed outbox actions remain unique.

### Edge cases

- **Concurrency:** approval and cancellation arriving together must be serialized by a version check or per-deployment lock; both transitions cannot commit from the same starting version.
- **Ordering:** a delayed `worker_started` event after cancellation is stale and should be recorded or rejected according to policy, not blindly accepted.
- **Retries:** duplicate approval or completion events need idempotent handling so notification and infrastructure actions are not repeated. Check a known event ID before classifying its old expected version as a new stale request.
- **Authorization:** an approval from the wrong actor is invalid even if its event type and version are otherwise valid; authorization must not be bypassed by retry handling.
- **Action ambiguity:** a worker may have started even if its acknowledgement was lost. Durable action keys and idempotent infrastructure APIs are still required after an atomic state commit.

Side effects should be emitted as durable actions tied to a committed transition; running them inside an in-memory state object can leave state and reality apart.

**Sketch** (illustrative pseudocode, not runnable):

```text
DeploymentController.handle(event):
    current = store.loadForUpdate(this.id)
    if handledEvents.contains(event.id):
        return DuplicateIgnored(current.state, current.version)
    if event.expectedVersion exists and event.expectedVersion != current.version:
        return StaleRejected(current.state, current.version)

    decision = current.state.handle(current, event)
    if decision.invalid or decision.stale or decision.duplicate:
        handledEvents.record(event.id, decision)
        return decision.withCurrentState(current)

    committed = store.commitIfVersionMatches(
        current.version,
        decision.nextState,
        decision.actions
    )
    if not committed:
        return StaleRejected(current.state, current.version)
    actionOutbox.appendAll(decision.actionKeys, decision.actions)
    handledEvents.record(event.id, decision)
    return AcceptedTransition(decision)

AwaitingApproval.handle(context, Approve):
    requireApproverRole(Approve.actor)
    return Transition(EXECUTING, actions = [StartWorkerOnce(context.id)])

RollingBack.handle(context, WorkerStarted):
    return StaleRejected(ROLLING_BACK, reason = OLD_EXECUTION_EPOCH)
```

## When to Use / When Not to Use

Use when:
- Behavior depends on internal lifecycle with explicit valid transitions, such as players, orders, connections, or deployments.
- Status-flag branches are spreading through many methods, and invalid, duplicate, and stale events need observable outcomes.
- Transition ownership, persistence, and side-effect semantics can be reviewed as one state machine.

Avoid when:
- A simple enum with one or two status checks captures all behavior and no meaningful transition rules exist; added state objects would only scatter simple logic.
- Behavior is selected by a caller for one stable step rather than evolving internally; Strategy fits that external variation better.
- The workflow requires long-running compensation, branching parallel activities, or durable timers beyond a state machine; use an explicit workflow orchestrator with State for local lifecycle decisions.

## Examples

Links to runnable code (same scenario, four languages):

- `examples/elixir/state/`
- `examples/dart/state/`
- `examples/go/state/`
- `examples/rust/state/`

Expected outcome: all four traces show accepted deployment transitions with named actions and some form of duplicate or stale-event handling. Elixir and Dart print outbox evidence, Go demonstrates policy-gated retry and stale-approval rejection, and Rust demonstrates stale-version and delayed-worker handling. Rust also prints a post-completion cancellation through its fallback handler; that implementation-specific line is not the terminal-state rule described above. Wording, transition coverage, and line counts vary by language.

Rendered output and source: [Example Gallery](../../examples/gallery.md#state).

## Anti-pattern / Failure Mode

- **Misuse:** state classes wrap a status enum while controllers and callers still assign status directly.
- **Review signal:** the same event is interpreted differently depending on which entry point receives it.

The serious operational failure is **splitting the decision from its commit and effects**. A state object can approve a worker in memory while another request commits cancellation, or a crash can persist `Executing` without its start action. Review for one serialized transition owner, compare-and-swap version checks, idempotent event recording, and outbox entries written in the same consistency boundary as the new state. Tests should race approval against cancellation, replay a known event ID with its original version, deliver worker events after rollback, and inject failure between action acknowledgement and transition recording; a happy-path enum test proves none of these guarantees.

## Related

- [Strategy](strategy.md) — Strategy selects an algorithm externally; State changes behavior as the context's own lifecycle evolves.
- [Template Method](template-method.md) — Template Method fixes a step sequence for subclasses, while State selects event behavior from the current lifecycle position.
- [Explicit State Ownership](../../principles/beam-otp.md#110-explicit-state-ownership) — reinforces having one serialized owner for mutable lifecycle state.

## Exercise

1. Add a `Rejected` state reachable only from `AwaitingApproval` through `reject`, with one `ReviewRejected` outbox action. Trace `dep-9` from version `2`, then replay the same rejection and submit a delayed approval from version `2`; verify that neither retry changes state nor repeats an action.
2. Race approval and cancellation from the same `AwaitingApproval` version, then inject a lost worker-start acknowledgement. Verify exactly one lifecycle commit wins, the loser receives stale or invalid feedback, and recovery uses the committed outbox action key rather than starting a second worker blindly.

## Self-check

- A retried approval carries the version from before its first successful commit. Why should it be recognized as a duplicate before being rejected as stale? <details><summary>Answer</summary>The known event ID proves this request was already handled. Returning the recorded duplicate result preserves idempotency, while treating it as a new stale request can confuse clients and risks inconsistent retry reporting.</details>
- Why is `complete` in `RollingBack` invalid but a worker event from an earlier execution epoch stale? <details><summary>Answer</summary>`complete` is not permitted by the current state's lifecycle rules. The worker event may have been valid when sent but lost that meaning after cancellation, so its epoch or version identifies it as outdated.</details>
- A deployment lets callers inject any state handler for each event. Why has this become Strategy-like and dangerous? <details><summary>Answer</summary>The caller, rather than the committed lifecycle, now chooses behavior and can bypass valid transitions. The context should select the handler from its current persisted state and commit only the transitions that state permits.</details>
