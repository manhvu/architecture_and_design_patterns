# Mediator

## Intent

Route all communication between peers through one hub object so peers never reference each other directly.

## Motivation

A chat room has users who message each other. If every user holds a pointer to every other user, adding, removing, or muting someone touches the whole mesh. A room hub that receives each message and forwards it to the right recipient collapses that mesh into spokes: users know the room, the room knows the users.

## Structure

```mermaid
flowchart LR
  Alice[Alice User] --> Room[Chat Room Mediator]
  Bob[Bob User] --> Room
  Room --> Alice
  Room --> Bob
```

- Colleagues (Alice, Bob) — send and receive through the mediator; hold no peer references.
- Mediator (Chat Room) — owns the directory and the routing rules; delivers each message.

## Consequences

- Benefit: peers stay simple and swappable; routing, muting, and logging rules live in one auditable place.
- Cost: the hub can grow into a god object if every rule piles in — split routing from policy when it swells.

## When to Use / When Not to Use

Use when:
- A mesh of peers manages each other directly and changes ripple everywhere.
- Routing rules (who hears what) deserve one visible owner.

Avoid when:
- Only two peers talk on a fixed path — a direct call is clearer than a hub.

## Examples

- `examples/elixir/mediator/`
- `examples/dart/mediator/`
- `examples/go/mediator/`
- `examples/rust/mediator/`

Expected outcome: Alice and Bob exchange two messages, each routed visibly through the room.

## Anti-pattern / Failure Mode

- Misuse: A mediator that becomes the god object holding all peer logic.
- Review signal: Peers that can only be tested through the full mediator mesh.
- See [depth](depth/mediator.md) for edge cases and failure walkthrough.

## Related

- [Observer](observer.md) — hub routing vs broadcasts.
- [Facade](../structural/facade.md) — peers through a hub vs one call for a subsystem.
- [Chat Router](../../practice/chat-router.md) — mediator screening with reversible moderation.

## Exercise

Add a third user plus a mute rule: messages from muted senders never deliver. Keep all routing logic inside the room — users must not check mute lists themselves.

## Self-check

- What do colleagues know about each other? <details><summary>Answer</summary>Nothing — each colleague only knows the mediator, which resolves recipients.</details>
- Where does a mute rule live? <details><summary>Answer</summary>In the mediator, so policy changes touch one hub instead of every user.</details>
- Mediator vs Observer: what differs? <details><summary>Answer</summary>Observer broadcasts one-to-many with no routing logic; Mediator peers talk many-to-many and the hub decides who gets what.</details>
