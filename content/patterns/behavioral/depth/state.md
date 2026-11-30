# State — Depth

> Main page: [state](../state.md).

## Basic Recap

State lets an object alter its behavior by delegating to an object representing
its current state. Each state defines which events are valid and which
transitions follow, while the context holds shared data and the current state.
This replaces scattered conditionals about lifecycle status with localized
behavior. State differs from Strategy because transitions belong to the
object's lifecycle rather than a caller freely selecting an algorithm.

## Complex Scenario

A deployment controller moves through draft, awaiting-approval, executing,
completed, failed, and rolling-back states. Approval is meaningful only while
awaiting approval, retry is allowed only under a failure policy, and cancellation
has different effects before and after execution begins. Each state handles
controller events and returns explicit transitions plus actions. The controller
persists its state and version so other services observe one coherent lifecycle.

**Edge cases**

- **Concurrency:** Approval and cancellation arriving together must be serialized
  by a version check or per-deployment lock; both transitions cannot commit from
  the same starting version.
- **Ordering:** A delayed worker-started event after cancellation is stale and
  should be recorded or rejected according to policy, not blindly accepted.
- **Retries:** Duplicate approval or completion events need idempotent handling
  so notification and infrastructure actions are not repeated.

Side effects should be emitted as durable actions tied to a committed transition;
running them inside an in-memory state object can leave state and reality apart.

**Sketch** (illustrative pseudocode, not runnable):

```text
DeploymentController.handle(event):
    current = store.loadForUpdate(this.id)
    decision = current.state.handle(current, event)

    if decision.invalid:
        return rejectionWithCurrentState(current)
    store.commitIfVersionMatches(current.version, decision.nextState)
    actionOutbox.appendAll(decision.actionKeys, decision.actions)
    return acceptedTransition(decision)

AwaitingApproval.handle(context, Approve):
    requireApproverRole(Approve.actor)
    return Transition(EXECUTING, actions = [StartWorkerOnce(context.id)])
```

## Anti-Pattern / Failure Modes

- **Misuse symptom:** State objects coexist with public status flags and ad hoc
  assignments elsewhere, so behavior and stored status disagree. A state class
  that directly performs long network calls also turns lifecycle decisions into
  untestable side-effect bundles.
- **Review signal:** Watch for transition logic duplicated in controllers,
  states reaching into unrelated services, and events accepted without checking
  the current version. Logs showing impossible transitions or repeated action
  keys indicate that the abstraction exists but the transition boundary is not
  atomic or idempotent.