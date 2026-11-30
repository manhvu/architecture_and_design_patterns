# Command

## Intent

Wrap each request as an object holding everything needed to run it, so calls can be queued, logged, and undone.

## Motivation

A TV remote has on, off, and undo buttons. Wiring the remote directly to lamp circuits means every new device rewrites the remote. Turning each press into a command object — one for "light on", one for "light off" — lets the remote store, replay, and reverse presses without knowing what a light is.

## Structure

```mermaid
flowchart LR
  Remote[Remote Invoker] --> Cmd[Command]
  Cmd --> OnCmd[LightOn Command]
  Cmd --> OffCmd[LightOff Command]
  OnCmd --> Light[Light Receiver]
  OffCmd --> Light
```

- Invoker (Remote) — holds commands and triggers them; keeps history for undo.
- Command (LightOn, LightOff) — packages one request plus its undo step.
- Receiver (Light) — the device that actually does the work when a command runs.

## Consequences

- Benefit: requests become storable values — queueable, loggable, replayable, and undoable.
- Cost: one small class per action; simple calls gain indirection that can feel heavy.

## When to Use / When Not to Use

Use when:
- Actions need undo, redo, queuing, scheduling, or logging.
- The sender of a request should not depend on the receiver's type.

Avoid when:
- Every call is fire-and-forget with no history need — a plain function call is simpler.

## Examples

- `examples/elixir/command/`
- `examples/dart/command/`
- `examples/go/command/`
- `examples/rust/command/`

Expected outcome: pressing on prints the light is ON, then undo prints it is OFF again.

## Anti-pattern / Failure Mode

- Misuse: Commands as glorified function calls with no queue, log, or undo need.
- Review signal: Command classes with one method that only forwards — indirection without benefit.
- See [depth](depth/command.md) for edge cases and failure walkthrough.

## Related

- [Memento](memento.md) — commands plus snapshots enable undo.
- [Strategy](state.md) — requests as objects vs swappable steps.
- [Order Pipeline](../../practice/order-pipeline.md) — commands separate payment variants from refunds.

## Exercise

Add a dim command that sets brightness to 50 and undoes back to the previous level. Store enough prior state in the command to make undo exact.

## Self-check

- Where does undo knowledge live? <details><summary>Answer</summary>In each command object, which captures the prior state or the inverse action — not in the remote or the light.</details>
- What does the invoker know about the receiver? <details><summary>Answer</summary>Nothing — it only knows the command interface, so new devices plug in without touching the remote.</details>
- Command vs Strategy: what differs? <details><summary>Answer</summary>Strategy swaps one step of an algorithm; Command packages a full request with context so it can be stored and reversed later.</details>
