# BEAM / OTP Design Principles

## 101. Let It Crash

**Definition.** Return expected domain and validation errors explicitly, but allow genuinely unexpected process failures to terminate the process so supervision can restore a known state.

**Rationale.** Catching every exception lets execution continue with assumptions and state that may no longer be valid. Process exit gives supervision an unambiguous recovery event; it is not a substitute for input validation, durable state, idempotent requests, or restart-loop control.

**Example.** Before, a worker rescued an unexpected corrupt-state error and continued acknowledging jobs, losing the job whose processing had failed. After removing that blanket rescue, the abnormal exit reaches its supervisor, which starts a transient replacement from clean initial state and logs the crash; the caller receives failure instead of a false acknowledgment, while an expected invalid payload still returns `{:error, :invalid}` without a restart.

**Anti-pattern / failure mode.** Crashing for routine user errors, swallowing unexpected exits, or restarting a deterministic failure until the supervisor exceeds its intensity. Review signal: broad rescue blocks suppress diagnostics, false success follows partial work, or crash logs repeat the same unrecoverable initialization error.

**Related.** [Supervision Tree](#104-supervision-tree-principle), [Fault Isolation](#102-fault-isolation-beamotp-supervision), [Behavior-Based Design](#109-behavior-based-design).

## 102. Fault Isolation (BEAM/OTP Supervision)

> Process-supervision scope — for service-level containment see [Fault Isolation (Distributed Services)](distributed-systems.md#49-fault-isolation-principle-distributed-services).

**Definition.** Place independent responsibilities in separate processes and supervision domains so a process failure does not implicitly destroy unrelated state or work.

**Rationale.** A BEAM process owns its heap and failure context, allowing another process to continue when one crashes. Isolation is bounded by the design: links, `:rest_for_one` or `:one_for_all` strategies, shared external resources, and a supervisor's own termination can deliberately or accidentally widen the failure domain.

**Example.** Before, every chat session ran inside one server loop; one malformed internal state terminated all sessions. After giving each session its own supervised process, an unexpected crash terminates and restarts only that session under `:one_for_one`, while other session processes continue handling messages; the affected client reconnects or retries rather than every user being disconnected.

**Anti-pattern / failure mode.** Assuming separate processes guarantee isolation while sharing mutable external state or linking unsupervised workers, and using a broad restart strategy without understanding its sibling restarts. Review signal: one session crash drops unrelated sessions or corrupts a resource they all mutate.

**Related.** [Share Nothing](#103-share-nothing), [Supervision Tree](#104-supervision-tree-principle), [Bulkhead](distributed-systems.md#39-bulkhead-principle), [Fault Isolation (Distributed Services)](distributed-systems.md#49-fault-isolation-principle-distributed-services).

## 103. Share Nothing

**Definition.** Keep mutable process state private and coordinate through messages rather than concurrently modifying shared memory; any shared table or external store needs an explicit ownership and concurrency contract.

**Rationale.** Private heaps eliminate data races on ordinary process terms and make each state transition observable in the owner's message handling. Message passing normally copies terms between process heaps, though implementation details such as large binaries do not change the ownership rule; public ETS tables reintroduce shared mutation.

**Example.** Before, two room processes performed read-modify-write on a public ETS counter, so two concurrent increments could both read `7` and leave `8`. After routing increments to the room's owning process, it handles each message against private state and returns `8` then `9`; no second process writes the counter, although an intentionally shared ETS cache would now require the same single-writer discipline.

**Anti-pattern / failure mode.** Treating ETS, persistent terms, or external mutable stores as exempt from ownership, or sending a capability to shared mutation while claiming share-nothing design. Review signal: lost updates depend on message interleaving and no process can account for every write.

**Related.** [Message Passing](#106-message-passing), [Fault Isolation](#102-fault-isolation-beamotp-supervision), [Explicit State Ownership](#110-explicit-state-ownership).

## 104. Supervision Tree Principle

**Definition.** Organize processes under supervisors whose child specs, restart types, strategies, and intensity limits define exactly which processes restart after which exits.

**Rationale.** A tree makes recovery a declared policy instead of ad hoc process spawning. `:one_for_one` can replace one failed child, while sibling-affecting strategies restore dependent groups; restart intensity stops endless recovery by terminating the supervisor and escalating failure when crashes remain persistent.

**Example.** Before, a crashed transient connection worker stayed dead until an operator noticed. After placing it under a `:one_for_one` supervisor with a `:transient` child spec, an abnormal exit starts one replacement from the child spec's initial arguments while unrelated workers keep running; the old PID, mailbox, and state are gone, a normal exit does not restart that transient child, and repeated crashes beyond the configured intensity terminate the supervisor instead of looping forever.

**Anti-pattern / failure mode.** Restarting non-idempotent work blindly, expecting supervision to restore process state or the old PID, and choosing high restart intensity to mask deterministic defects. Review signal: clients keep a stale PID, recovery storms exhaust dependencies, or sibling processes restart without a documented dependency.

**How to read the crash/restart view:** an abnormal transient-child exit is evaluated against both policy and restart intensity. A permitted `:one_for_one` restart creates a new process from its child spec; it does not resume the failed process or preserve its state.

```mermaid
flowchart TD
  Crash["Transient worker exits abnormally"] --> Exit["Linked supervisor receives exit signal"]
  Exit --> Policy{"Do child policy and restart<br/>intensity permit recovery?"}
  Policy -->|No: ineligible exit or intensity exceeded| Stop["No worker restart<br/>supervisor termination may escalate"]
  Policy -->|Yes| Strategy["Apply one_for_one<br/>restart only failed child"]
  Strategy --> Start["Start replacement from child spec<br/>new PID, clean initial state"]
  Start --> Client["Client rediscovers PID<br/>retry only safe operations"]
  Start --> Later["A later abnormal exit<br/>counts against restart intensity"]
  Later --> Policy
```

**Caption and text equivalent.** The supervisor first checks the child's restart type and its own intensity budget. If recovery is allowed, `:one_for_one` starts only a replacement with a new PID and clean state; clients must rediscover it and decide whether retry is safe. If the exit is ineligible or crashes exceed the budget, no worker restart rescues the failure, and supervisor termination can propagate recovery upward.

**Related.** [Let It Crash](#101-let-it-crash), [Process-per-Responsibility](#105-process-per-responsibility), [Behavior-Based Design](#109-behavior-based-design).

## 105. Process-per-Responsibility

**Definition.** Give a process a cohesive responsibility and state lifetime so its concurrency, failure, and restart boundaries are meaningful.

**Rationale.** A process that owns unrelated connection, workflow, and persistence state forces one crash or restart to discard all of them. Separate responsibilities let supervision choose an appropriate scope and reveal which interactions need messages, backpressure, or recovery.

**Example.** Before, one process handled a socket, priced a checkout, and wrote the order; a pricing crash lost the connection and an in-flight database operation together. After separating connection ownership, checkout coordination, and persistence into supervised processes, an unexpected pricing-worker exit restarts only that worker under `:one_for_one`; the connection process can report a retryable failure and the persistence owner retains a consistent state rather than sharing the crash.

**Anti-pattern / failure mode.** Creating a process for every tiny function, or concentrating all state in one server because message design feels inconvenient. Review signal: schedulers or mailboxes overload around unrelated work, and one restart resets state with unrelated lifetimes.

**Related.** [Supervision Tree](#104-supervision-tree-principle), [Message Passing](#106-message-passing), [Explicit State Ownership](#110-explicit-state-ownership).

## 106. Message Passing

**Definition.** Coordinate processes by explicit messages, using asynchronous casts for fire-and-forget notification and synchronous calls when a reply or backpressure is required.

**Rationale.** Messages make ownership boundaries visible without sharing heaps. Asynchrony decouples the sender but can hide overload; a call provides a result and naturally waits, yet its timeout can leave the request outcome uncertain because the server may still execute it.

**Example.** Before, checkout cast an inventory reservation and immediately showed success, even when the owner later rejected an out-of-stock request. After using a bounded synchronous call, the owner replies `{:ok, reservation}` or `{:error, :out_of_stock}`, so the UI displays success only after reservation; a timeout returns an explicit uncertain outcome and does not blindly repeat a non-idempotent reservation.

**Anti-pattern / failure mode.** Treating every synchronous call as shared memory, using unbounded casts for work that needs admission control, or assuming a timed-out request was not executed. Review signal: mailbox length and queue age grow without a reply path, or retries duplicate effects after caller timeouts.

**Related.** [Share Nothing](#103-share-nothing), [Location Transparency](#107-location-transparency), [Backpressure](distributed-systems.md#48-backpressure-principle).

## 107. Location Transparency

**Definition.** Reuse message protocols across local and remote process interactions while making network latency, disconnection, partial failure, and security explicit at the boundary.

**Rationale.** A uniform destination abstraction simplifies location-independent code, but remote communication cannot inherit local timing and atomicity assumptions. Timeouts and monitoring bound waiting; they cannot prove that a remote side effect did not happen, so safe retries still require idempotency or reconciliation.

**Example.** Before, a remote request used an infinite local-style call and a network partition stalled the caller until its own supervision failed. After retaining the same message schema but adding a 500 ms deadline and node monitoring, the caller returns an explicit unavailable result when the deadline expires; an idempotency key allows a later safe retry without assuming the first remote request had no effect.

**Anti-pattern / failure mode.** Claiming distribution is invisible, serializing arbitrary closures or unrestricted atoms as a convenience, or retrying every remote timeout automatically. Review signal: one unreachable node consumes callers indefinitely or produces duplicate operations after reconnection.

**Related.** [Message Passing](#106-message-passing), [Timeout](distributed-systems.md#41-timeout-principle), [Statelessness](api.md#83-statelessness-principle).

## 108. Preemptive Scheduling

**Definition.** Rely on reduction-based BEAM preemption for ordinary process code, while chunking heavy work and isolating native operations that cannot yield from normal schedulers.

**Rationale.** Preemption lets many processes share scheduler threads responsively, but a long-running NIF or other non-yielding native work sits outside that protection. Dirty schedulers or smaller batches prevent one job from delaying unrelated processes, at the cost of explicit work sizing and resource limits.

**Example.** Before, a five-second native image operation ran on a normal scheduler and unrelated GenServer calls on that scheduler observed multi-second latency spikes. After moving the bounded native job to a dirty CPU scheduler and chunking the surrounding BEAM work, ordinary calls resume between reductions and no longer wait behind that five-second operation; saturation of the dirty pool remains separately observable and bounded.

**Anti-pattern / failure mode.** Assuming preemption makes every NIF safe, starting unbounded dirty jobs, or adding arbitrary sleeps instead of meaningful work chunks. Review signal: scheduler wall time and run queues spike together with long native calls while unrelated message latency degrades.

**Related.** [Concurrency over Parallelism](performance.md#61-concurrency-over-parallelism), [Process-per-Responsibility](#105-process-per-responsibility), [Backpressure](distributed-systems.md#48-backpressure-principle).

## 109. Behavior-Based Design

**Definition.** Implement standard OTP behaviors such as GenServer and Supervisor so lifecycle, message replies, system messages, and supervision integration follow established contracts.

**Rationale.** Behaviors separate generic process machinery from application callbacks, reducing omissions in initialization, termination, synchronous replies, and release handling. They do not remove the need to bound callback work or design restart and state-recovery semantics.

**Example.** Before, a hand-written loop handled client messages but ignored OTP system messages and sometimes forgot to reply, leaving callers waiting until timeout and observers without standard diagnostics. After implementing `GenServer` callbacks and a supervisor child spec, each `handle_call` explicitly replies or returns an error, the supervisor owns lifecycle recovery, and standard OTP tooling can inspect the server; a slow callback still blocks that server and must be bounded separately.

**Anti-pattern / failure mode.** Reimplementing GenServer poorly, using a behavior as proof that arbitrary callback code is safe, or catching every callback exception to keep a broken loop alive. Review signal: custom loops miss system messages or replies and lifecycle behavior differs between otherwise equivalent workers.

**Related.** [Supervision Tree](#104-supervision-tree-principle), [Let It Crash](#101-let-it-crash), [Explicit State Ownership](#110-explicit-state-ownership).

## 110. Explicit State Ownership

**Definition.** Name the single process responsible for each mutable state transition and route reads or writes through its explicit protocol, with persistence and recovery defined outside that process when needed.

**Rationale.** One owner serializes updates to its private state, removing competing read-modify-write sequences and making ordering explainable. That owner can become a bottleneck or lose volatile state on restart, so mailbox bounds, snapshots, and recovery remain part of the contract.

**Example.** Before, two processes read counter `7` from shared ETS and both wrote `8`, losing one increment. After one GenServer owns the counter and handles increment messages sequentially, callers receive replies `8` and `9`; after an abnormal restart the counter returns to its declared recovered snapshot rather than appearing to retain the old process's heap automatically.

**Anti-pattern / failure mode.** Giving several processes write access “just for speed,” exposing mutable internals in messages, or assuming ownership supplies durability. Review signal: lost updates and inconsistent reads persist, the owner's mailbox grows without bound, or restart semantics cannot explain which state survives.

**Related.** [Single Writer](distributed-systems.md#46-single-writer-principle) for distributed-state serialization, [Share Nothing](#103-share-nothing), [Message Passing](#106-message-passing).
