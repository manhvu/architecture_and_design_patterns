# State

## Intent

Let an object change its behavior when its internal status changes, by delegating each request to its current state object.

## Motivation

A music player behaves differently stopped, playing, and paused: pressing play from stopped starts the track, from paused it resumes, and pressing pause while stopped does nothing. A nest of status flags in the player turns every button into a branch maze. Giving each status its own object — stopped, playing, paused — lets the player delegate the press to whichever state is active, and transitions become explicit moves between states.

## Structure

```mermaid
flowchart LR
  Player[Player Context] --> St[State]
  St --> Stopped[Stopped]
  St --> Playing[Playing]
  St --> Paused[Paused]
  Stopped --> Playing
  Playing --> Paused
  Paused --> Playing
```

- Context (Player) — holds the current state and forwards button presses to it.
- State — the shared press-handling contract.
- Concrete states (Stopped, Playing, Paused) — implement presses for that status and trigger transitions.

## Consequences

- Benefit: each status's rules live alone; transitions are explicit and new states plug in cleanly.
- Cost: more small classes, and transitions scattered across states can be hard to survey — keep a transition list in the docs.

## When to Use / When Not to Use

Use when:
- Behavior depends on internal status with explicit allowed transitions (players, orders, connections).
- Status-flag branches are spreading through many methods.

Avoid when:
- Behavior is picked once by the caller rather than evolving internally — that is Strategy, not State.

## Examples

- `examples/elixir/state/`
- `examples/dart/state/`
- `examples/go/state/`
- `examples/rust/state/`

Expected outcome: pressing play then pause prints each state change in order.

## Anti-pattern / Failure Mode

- Misuse: A state machine with two states and no transitions — an enum would do.
- Review signal: Transition logic scattered across states instead of owned explicitly.
- See [depth](depth/state.md) for edge cases and failure walkthrough.

## Related

- [Strategy](strategy.md) — object transitions itself vs caller injects the variant.
- [Template Method](template-method.md) — status-driven behavior vs fixed skeleton.
- [Explicit State Ownership](../../principles/beam-otp.md#110-explicit-state-ownership) — one owner per state.

## Exercise

Add a "stop" action returning to Stopped from either Playing or Paused. Then make pause-from-Stopped print "already stopped" instead of changing state.

## Self-check

- Who triggers transitions? <details><summary>Answer</summary>The concrete state objects (or the context on their instruction) — transitions ride on behavior, not on external if-chains.</details>
- State vs Strategy: what differs? <details><summary>Answer</summary>Strategy's variant is chosen by the caller; State's active variant changes itself as the object's status evolves.</details>
- Where is the transition map? <details><summary>Answer</summary>Distributed across state objects here; for many states, centralize it in a table on the context instead.</details>
