# Command — Depth

> Main page: [command](../command.md).

## Basic Recap

Command turns a request into an object containing the action and the data needed
to perform it. Invokers can queue, schedule, log, or route commands without
knowing receiver details. Receivers implement the actual work, while command
handlers connect the two. Undo is possible only when the domain offers a real
inverse or compensation; storing an object does not automatically make its
effects reversible.

## Complex Scenario

A deployment platform represents scale, restart, and configuration-change
requests as commands placed on a durable work queue. The API validates and
serializes intent, the scheduler chooses a worker, and a handler invokes the
infrastructure receiver. Operators can inspect pending requests and cancel work
that has not started. Each command carries a stable identifier, target version,
and authorization context captured at submission time.

**Edge cases**

- **Retries:** Queue redelivery after worker failure must not scale a service
  twice, so handlers use idempotency records or reconcile actual target state.
- **Ordering:** A restart submitted before a configuration change may be invalid
  after it; target versions and per-target sequencing prevent stale commands from
  overtaking newer intent.
- **Memory pressure:** A durable backlog should store compact payloads and claim
  work in batches rather than loading every pending command into worker memory.

A user-facing undo operation should issue a new compensating command with its
own policy and audit record, not blindly replay mutable receiver state. Queue
persistence also needs an explicit retention policy for authorization data and
payloads that may contain sensitive configuration.

**Sketch** (illustrative pseudocode, not runnable):

```text
worker.claimBatch(limit):
    for command in batch:
        if command.targetVersion < currentVersion(command.target):
            markSuperseded(command)
            continue
        execution = executions.beginOrLoad(command.id)
        if not execution.completed:
            result = registry.handler(command.type).handle(command)
            executions.completeOnce(command.id, result)
        acknowledgeAfterDurablyRecording(command)
```

## Anti-Pattern / Failure Modes

- **Misuse symptom:** One command class contains a giant type switch and all
  receiver logic, recreating procedural dispatch behind a fashionable name.
  Serializing live services, credentials, or open connections into queued
  commands is another failure that makes replay unsafe.
- **Review signal:** Look for commands without stable identifiers, handlers with
  non-idempotent external calls, and `undo` methods that assume external systems
  have not changed. Queue metrics should distinguish duplicate delivery from new
  submissions; a lack of execution records makes retries impossible to audit.