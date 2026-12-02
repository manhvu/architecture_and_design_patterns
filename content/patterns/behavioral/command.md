# Command

## Intent

Represent a request as a value that carries its action and required input behind a common execution contract. An invoker can then store, schedule, retry, log, or compensate that request without knowing the receiver's implementation.

## Motivation

A TV remote has on, off, and undo buttons for a lamp. Wiring each button directly to lamp operations makes the remote depend on every device and leaves no useful representation of what was pressed for later undo. Adding a fan would require new device-specific remote code and a new undo branch.

Command turns a press into a `LightOnCommand` or `LightOffCommand` containing the receiver and action data. The remote triggers only the command contract and can retain executed commands as history. Consequently, device-specific work stays with the command and receiver, while queuing and history become properties of the invoker rather than special cases in each button.

## Structure

**How to read this diagram:** a button press asks the invoker to execute a command. The invoker depends on the common command contract, concrete commands implement that contract, and only those commands translate the request into receiver operations.

```mermaid
flowchart LR
  Button["Remote button<br/>client"] -->|activates| Remote["Remote<br/>invoker and history"]
  Remote -->|execute through contract| Command["Command<br/>execute and undo contract"]
  On["LightOnCommand<br/>concrete command"] -->|implements| Command
  Off["LightOffCommand<br/>concrete command"] -->|implements| Command
  On -->|turn on| Light["Light<br/>receiver"]
  Off -->|turn off| Light
```

- **Remote button (client)** — creates or selects a command for one user intent.
- **Remote (invoker)** — decides when execution happens and owns queueing or history, not lamp mechanics.
- **Command** — defines execution inputs and results, plus undo semantics when the domain supports them.
- **LightOnCommand and LightOffCommand** — bind one action to its receiver and any prior state or compensation data it needs.
- **Light (receiver)** — performs the actual device operation without knowing about buttons, queues, or history.

## Consequences

- **Benefit:** a request becomes inspectable data with a lifetime, so scheduling, durable logging, authorization capture, and replay can happen outside the receiver.
- **Benefit:** invokers and receivers vary independently because concrete commands provide the translation boundary.
- **Cost:** simple immediate calls gain command types, registries, execution records, and serialization concerns that may not repay their overhead.
- **Boundary condition:** persistence does not guarantee safe retry or undo. Side effects need stable IDs and idempotency, while reversal needs a valid inverse or a new compensation that accounts for intervening changes.

## Basic Recap

The invoker owns when a request runs, the command owns what was requested, and the receiver owns how the domain operation works. Moving those responsibilities apart makes the request available to infrastructure as a storable value rather than a one-time stack frame. Undo is a domain decision, not a free feature of object packaging: exact state restoration and compensating action are different strategies. If only one immediate algorithm variant is needed, Strategy or a direct call may be simpler.

## Complex Scenario

A deployment platform submits scale, restart, and configuration-change commands to a durable queue. The API validates intent and stores a compact payload, stable command ID, target version, and submission-time authorization context. A scheduler claims bounded batches, a worker dispatches to a registered handler, and the infrastructure receiver changes the target system. Operators can inspect pending work, cancel commands that have not started, and request compensation for an applied change.

**Scenario handoff:** the remote becomes the scheduler and worker, a button press becomes API submission, `LightOnCommand` becomes `ScaleCommand`, and the lamp becomes the infrastructure receiver. The remote's in-memory history becomes execution and action journals. Unlike undoing a lamp toggle, deployment reversal cannot assume the target is unchanged, so user-facing undo submits a new compensating command with fresh authorization and its own audit record.

### Worked queue, retry, and compensation trace

Start with `ScaleCommand(cmd-41, target=svc-a, targetVersion=7, replicas=5)`. The first claim applies it. An acknowledgment is then lost, causing redelivery of the same command. Later, an operator requests a reduction to two replicas as `CompensatingCommand(cmd-42, targetVersion=8)`.

**How to read this diagram:** the normal path records execution before acknowledgment. The alternatives show an acknowledgment failure using the execution record to avoid a second scale, and undo entering the same queue as a new audited request.

```mermaid
sequenceDiagram
  autonumber
  participant API as DeploymentAPI
  participant Q as CommandQueue
  participant W as Worker
  participant E as ExecutionStore
  participant I as InfrastructureReceiver

  API->>Q: enqueue(cmd-41, svc-a, version=7, replicas=5)
  Q->>W: claimBatch(limit=1) returns cmd-41
  W->>E: beginOrLoad(cmd-41)
  E-->>W: new execution
  W->>I: scale(svc-a, replicas=5, version=7)
  I-->>W: applied version=7
  W->>E: completeOnce(cmd-41, result)
  W->>Q: acknowledge(cmd-41)
  Q-->>API: completed(cmd-41)

  alt Acknowledgment lost and cmd-41 redelivered
    Q->>W: claimBatch(limit=1) returns cmd-41
    W->>E: beginOrLoad(cmd-41)
    E-->>W: completed result already recorded
    W-->>Q: return recorded result without scaling again
  else Operator requests undo
    API->>Q: enqueue(cmd-42, svc-a, version=8, replicas=2)
    Q->>W: claimBatch(limit=1) returns cmd-42
    W->>E: beginOrLoad(cmd-42)
    E-->>W: new compensating execution
    W->>I: scale(svc-a, replicas=2, version=8)
    I-->>W: compensation applied version=8
    W->>E: completeOnce(cmd-42, audited result)
  end
```

### Walkthrough and observable outcome

1. The API enqueues `cmd-41`; the queue, not the infrastructure receiver, owns its pending lifetime.
2. The worker claims one item, creates or loads its execution record, and asks the receiver to scale `svc-a` to five replicas at version 7.
3. Completion is recorded before acknowledgment, giving a later delivery a durable fact to consult. The API observes `completed(cmd-41)`.
4. If the acknowledgment is lost, redelivery finds the completed record and returns its recorded result. The observable receiver history still contains one scale for `cmd-41`, not two.
5. Undo does not rewind the queue or overwrite history. It enqueues `cmd-42`, which applies two replicas at version 8 and leaves a separate execution record linked to the operator's compensation request.

### Edge cases

- **Retries and crash windows:** redelivery must not scale twice. If the receiver succeeds before the execution record commits, recovery must reconcile by command ID or actual target state rather than assuming either outcome.
- **Ordering:** a restart created before a configuration change may be stale afterward. Target versions and per-target sequencing prevent old intent from overtaking newer work.
- **Compensation:** restoring five replicas to two is not necessarily the inverse of every scale action. Current state, policy, and intervening operator changes must be checked before dispatch.
- **Memory and sensitive data:** compact payloads and bounded claims limit worker memory, while retention rules must cover authorization context and secrets in queued configuration.
- **Cancellation:** a canceled-but-unstarted command differs from an already executing one; the latter needs reconciliation or compensation, not simple queue removal.

**Sketch** (illustrative pseudocode, not runnable):

```text
Worker.claimBatch(limit):
    for command in CommandQueue.nextBatch(limit):
        if command.targetVersion < currentVersion(command.target):
            markSuperseded(command)
            continue

        execution = ExecutionStore.beginOrLoad(command.id)
        if execution.completed:
            acknowledgeWithRecordedResult(command)
            continue

        result = registry.handler(command.type).handle(command)
        ExecutionStore.completeOnce(command.id, result)
        acknowledgeAfterDurablyRecording(command)

DeploymentAPI.undo(command, desiredState):
    requireFreshAuthorization(command)
    return CommandQueue.enqueue(CompensatingCommand(
        newId(), command.target, nextVersion(command.target), desiredState
    ))
```

## When to Use / When Not to Use

Use when:
- Requests need a lifetime beyond the original call, such as durable queueing, scheduling, auditing, cancellation, retry, or compensation.
- The invoker should choose timing while commands and receivers own operation-specific behavior.
- Stable identities, payloads, and execution records can make side effects recoverable and auditable.

Avoid when:
- A direct synchronous function call already provides the needed behavior and no request history or scheduling boundary exists.
- The only goal is swapping a stateless algorithm; Strategy has less request-lifecycle machinery.
- External effects cannot be identified, reconciled, or compensated safely; adding a queue without those guarantees increases operational risk rather than removing it.

## Examples

Links to runnable code (same deployment scenario, four languages):

- `examples/elixir/command/`
- `examples/dart/command/`
- `examples/go/command/`
- `examples/rust/command/`

Expected outcome: every implementation reports bounded batching, stale-version supersession, idempotent redelivery, and compensation as a separate command rather than replay. Dart and Go execute compensating scale requests, Elixir returns a compensation descriptor, and Rust prints the compensation and retention policies. Dart, Go, and Rust visibly avoid duplicate receiver effects on retry; Elixir prints the corresponding idempotency checkpoint. Output wording and line counts differ by language.

Rendered output and source: [Example Gallery](../../examples/gallery.md#command).

## Anti-pattern / Failure Mode

- **Misuse:** command classes merely forward immediate calls although no queue, history, scheduling, or undo requirement exists.
- **Review signal:** every command has one pass-through method and callers still manage all lifecycle concerns themselves.

The larger failure is treating serialization as a reliability guarantee. Commands with no stable IDs, handlers with non-idempotent external calls, or execution records written without considering crash windows can repeat financial or infrastructure effects. Avoid serializing live services, credentials, or open connections; store compact data and resolve capabilities at execution time. Review stale-version tests, crash recovery between receiver commit and execution commit, duplicate-delivery metrics, and compensation under changed target state. A giant type switch inside one command is procedural dispatch with extra packaging, not a useful command boundary.

## Related

- [Memento](memento.md) — snapshots can support exact state restoration, whereas Command can also model a new compensating action.
- [Strategy](strategy.md) — Strategy swaps one algorithm behind a context; Command packages an entire request with data and lifecycle semantics.
- [Order Pipeline](../../practice/order-pipeline.md) — uses explicit request boundaries to distinguish payment execution from later refunds and compensation.

## Exercise

1. Add a configuration command that changes a service from three to five replicas, redeliver it after recording completion, and verify that the receiver history contains one effect. Then submit a stale version and verify that it is marked superseded rather than executed.
2. Simulate an external operator changing the replica count before undo. Submit a compensating command with a new ID and target version, and verify a separate audit record and explicit final state. For the introductory remote, add a dim command that restores the exact previous brightness only if no later change conflicts.

## Self-check

- Why does storing a command not automatically make retry safe? <details><summary>Answer</summary>The receiver may perform the side effect again after redelivery or a crash. Stable identity, execution records, and reconciliation are needed to make completion observable and prevent duplicates.</details>
- Why should deployment undo usually be a new command? <details><summary>Answer</summary>The target may have changed, so reversal needs fresh policy and authorization decisions plus its own audit trail. Blindly replaying prior state can overwrite newer intent.</details>
- When is Strategy a better boundary? <details><summary>Answer</summary>When a context only needs a peer algorithm selected for one step and the request does not need queueing, durable identity, history, or later compensation.</details>
