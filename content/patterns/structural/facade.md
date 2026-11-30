# Facade

## Intent

Offer one simple entry step that sequences a handful of subsystem steps, so callers start a complex job without learning each device.

## Motivation

Movie night needs three gadgets driven in order: dim the lights, lower the screen, then play picture with sound. Every viewer who drives the projector, screen, and speakers directly must remember the order and each device's quirks, and guests simply give up. A home-theater facade exposes one `start_movie` step that runs the dim-lower-play sequence, so the living room behaves like one machine.

## Structure

```mermaid
flowchart LR
  Viewer --> Theater[Home Theater Facade]
  Theater --> Lights
  Theater --> Screen
  Theater --> Sound
```

- Facade (Home Theater) — owns the `start_movie` sequence and hides device order.
- Subsystems (Lights, Screen, Sound/Projector) — each performs its own single step.
- Client (Viewer) — calls one step instead of coordinating three devices.

## Consequences

- Benefit: the common path becomes one memorable call; subsystem ordering lives in exactly one place.
- Cost / trade-off: the facade can hide power features — unusual sequences still need direct subsystem access.

## When to Use / When Not to Use

Use when:

- One routine sequence covers most callers and subsystem order is easy to get wrong.
- You want a stable entry point while subsystems keep evolving underneath.

Avoid when:

- Callers mostly need custom orders or fine-grained control — the facade becomes a pass-through they bypass.
- The "simplification" keeps growing until it mirrors every subsystem knob.

## Examples

Links to runnable code (same scenario, four languages):

- `examples/elixir/facade/`
- `examples/dart/facade/`
- `examples/go/facade/`
- `examples/rust/facade/`

Expected outcome: one `start_movie` call prints the dim, lower, and play steps in order.

## Anti-pattern / Failure Mode

- Misuse: A facade that grows every subsystem method — a new god object.
- Review signal: Callers bypassing the facade because it hides what they need.
- See [depth](depth/facade.md) for edge cases and failure walkthrough.

## Related

- [Adapter](adapter.md) — simplify vs translate.
- [Mediator](../behavioral/mediator.md) — one call driving a subsystem vs peers talking through a hub.
- [API Consistency](../../principles/api.md#82-api-consistency-principle) — facades should stay uniform.

## Exercise

Add a `shut_down` step that reverses the sequence (stop playback, raise screen, brighten lights). Callers must still use one call, and the start order must stay unchanged.

## Self-check

- What does the facade own? <details><summary>Answer</summary>The ordering and coordination of subsystem steps — not the device behavior itself.</details>
- Facade vs Adapter: what differs? <details><summary>Answer</summary>Facade simplifies many steps into one; Adapter translates one interface into another.</details>
- When should callers bypass it? <details><summary>Answer</summary>For unusual sequences or fine control the single routine does not cover.</details>
