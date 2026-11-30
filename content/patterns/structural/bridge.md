# Bridge

## Intent

Split a control hierarchy from the device hierarchy it drives, so remotes and devices can each grow without forcing a new class for every combination.

## Motivation

A shop sells two device brands — a Sony TV and an LG speaker — and two remotes — a basic remote and a mute remote. Encoding every pair as its own class (basic-remote-for-Sony, mute-remote-for-LG, and so on) means each new brand multiplies the remote code. The bridge keeps one remote side that delegates to a device contract, so adding a brand means writing one device, and adding a remote feature means writing one remote.

## Structure

```mermaid
flowchart LR
  Basic[Basic Remote] --> Device
  Mute[Mute Remote] --> Device
  Device --> Sony[Sony TV]
  Device --> LG[LG Speaker]
```

- Abstraction (Basic Remote) — owns the power flow; delegates brand-specific steps to the device.
- Refined abstraction (Mute Remote) — extends the remote with a mute step, still delegating.
- Implementor (Device) — the shared brand contract (`turn_on`, `mute`).
- Concrete implementors — Sony TV and LG Speaker with brand-specific behavior.

## Consequences

- Benefit: remotes and brands vary independently — one new unit per addition instead of a combination explosion.
- Cost / trade-off: an extra delegation layer; simple one-remote-one-device setups gain indirection they do not need.

## When to Use / When Not to Use

Use when:

- Two dimensions (controls × devices, views × renderers) would otherwise multiply into combined classes.
- Either side is expected to grow on its own release cycle.

Avoid when:

- Only one remote and one device exist with no growth foreseen — direct calls are simpler.
- The two sides never change independently; the split buys nothing.

## Examples

Links to runnable code (same scenario, four languages):

- `examples/elixir/bridge/`
- `examples/dart/bridge/`
- `examples/go/bridge/`
- `examples/rust/bridge/`

Expected outcome: a basic remote powers on the Sony TV and a mute remote silences the LG speaker.

## Anti-pattern / Failure Mode

- Misuse: Splitting one dimension that never varies into two hierarchies.
- Review signal: Abstraction and implementation changing in lockstep anyway.
- See [depth](depth/bridge.md) for edge cases and failure walkthrough.

## Related

- [Adapter](adapter.md) — grow both sides independently vs fit one side to the other.
- [Strategy](../behavioral/strategy.md) — vary implementation of one step vs vary both dimensions.
- [Composition over Inheritance](../../principles/general-design.md#12-composition-over-inheritance) — the principle behind the split.

## Exercise

Add a Philips TV device (no remote edits) and a sleep-timer remote that wraps any device. Both new units must work with the existing opposite side untouched.

## Self-check

- What does the remote hold? <details><summary>Answer</summary>A reference to the device contract, not a concrete brand — it delegates brand steps.</details>
- Bridge vs Adapter: what differs? <details><summary>Answer</summary>Bridge is designed up front to separate two growing dimensions; Adapter retrofits one fixed mismatch.</details>
- When does Bridge pay off? <details><summary>Answer</summary>When either dimension grows — each addition costs one unit, not a full cross-product.</details>
