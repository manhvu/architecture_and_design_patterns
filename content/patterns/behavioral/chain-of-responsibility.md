# Chain of Responsibility

## Intent

Pass a request along a chain of handlers until one of them handles it, so the sender never picks the receiver directly.

## Motivation

A help desk gets tickets with severity 1, 2, or 3. Level 1 staff solve easy tickets, level 2 takes harder ones, and the manager takes the rest. Hard-coding "if severity then route" in the ticket form means every staffing change edits the form. Chaining handlers instead lets each level either resolve the ticket or forward it, and the form just hands the ticket to the head of the chain.

## Structure

```mermaid
flowchart LR
  Client[Client Ticket Form] --> L1[Level1 Handler]
  L1 --> L2[Level2 Handler]
  L2 --> Mgr[Manager Handler]
```

- Client — submits the request to the head of the chain only.
- Handler (Level1, Level2, Manager) — checks whether it can handle the request; handles it or forwards to the next link.
- Successor link — each handler holds the next handler; the tail either handles everything or reports failure.

## Consequences

- Benefit: sender and receivers stay decoupled; the chain can be reordered or extended without touching the sender.
- Cost: a request can fall off the end unhandled, and long chains are harder to trace when debugging.

## When to Use / When Not to Use

Use when:
- More than one unit could handle a request and the right one depends on runtime data like severity.
- The set or order of handlers changes often.

Avoid when:
- Exactly one receiver is known at send time, or every request must be guaranteed handled by a specific unit.

## Examples

- `examples/elixir/chain-of-responsibility/`
- `examples/dart/chain-of-responsibility/`
- `examples/go/chain-of-responsibility/`
- `examples/rust/chain-of-responsibility/`

Expected outcome: a severity-2 ticket passes Level1 and is handled at Level2, printing two lines.

## Anti-pattern / Failure Mode

- Misuse: A chain where no handler claims the request and the drop is silent.
- Review signal: Requests falling through with no observability on who saw them.
- See [depth](depth/chain-of-responsibility.md) for edge cases and failure walkthrough.

## Related

- [Command](command.md) — pass along vs package as an object.
- [Mediator](mediator.md) — chain vs hub routing.
- [Complete Mediation](../../principles/security.md#65-complete-mediation) — check on every access in the chain.

## Exercise

Add a severity-3 ticket that reaches the manager. Then add a severity-9 ticket and decide: should the tail print "unhandled", or should the manager handle anything? Document your choice.

## Self-check

- Who picks the final handler? <details><summary>Answer</summary>No one up front — each handler decides locally to handle or forward, so the receiver emerges from the chain walk.</details>
- What happens with no willing handler? <details><summary>Answer</summary>The request exits the tail unhandled unless you add a default handler or an explicit failure report.</details>
- Chain vs Strategy: what differs? <details><summary>Answer</summary>Strategy picks one variant up front; Chain tries handlers in order until one claims the request.</details>
