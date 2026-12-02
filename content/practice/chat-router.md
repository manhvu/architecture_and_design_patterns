# Capstone: Moderated Multi-Room Chat Router

## Track

Design-only

## Brief

A community platform is adding moderated rooms to its existing chat service, where users currently hold direct references to room delivery and storage components. Messages need per-user rate limits, role checks, and configurable content screening before anyone receives them. Moderators must be able to hide a message and later undo that action without losing the original content or the moderation history. Design a router that keeps room coordination centralized, allows screening rules to evolve, and supports independent delivery and audit subscribers.

## Constraints

- The service must sustain 5,000 messages per second across 2,000 active rooms with accepted-message routing below 150 ms at p95.
- Four application instances run concurrently, so per-user and per-room rate counters must be atomic across instances.
- A three-person backend team maintains the existing HTTP/WebSocket stack and a shared Redis deployment.
- Screening chains differ by room, but every chain must end in an explicit allow, reject, or quarantine decision.
- Only senior moderators may restore hidden content, and every hide and restore must retain actor, reason, and timestamp.

## Required Patterns

- [Mediator](../patterns/behavioral/mediator.md) — **WHY:** a room mediator can coordinate participants, persistence, screening, and delivery without giving every peer references to every other component.
- [Chain of Responsibility](../patterns/behavioral/chain-of-responsibility.md) — **WHY:** rate limiting, authorization, and content screening are ordered handlers that can stop processing or pass a message to the next policy.
- [Observer](../patterns/behavioral/observer.md) — **WHY:** WebSocket delivery, metrics, and audit recording can subscribe to accepted or moderated outcomes without becoming links in the screening chain.
- [Memento](../patterns/behavioral/memento.md) — **WHY:** a private snapshot of message visibility and content state enables authorized restoration while keeping message internals encapsulated.

## Workflow and Worked Outcome

Start in room `room-blue` with authenticated member `U-17` submitting message `M-501`, correlation ID `corr-501`, and content `Release notes are ready`. Its room-specific chain is rate limit, membership and role authorization, then content screening. The accepted message is version `1`. Moderator `Mod-8` later hides it with command `H-900` and reason `abuse report`, then senior moderator `Senior-3` restores it with command `R-901` and reason `appeal upheld`.

**How to read this sequence:** the Mediator is the only coordinator of screening, persistence, moderation, and outcome publication. The Chain of Responsibility returns an explicit terminal decision. Explicit HideMessageCommand and RestoreMessageCommand objects carry moderation intent, while the message originator creates and consumes an opaque, versioned Memento. Observer delivery, metrics, and audit react only after commit and only to events scoped to their room.

```mermaid
sequenceDiagram
  participant Sender
  participant Mediator as Room Mediator
  participant Chain as Room Screening Chain<br/>ALLOW REJECT QUARANTINE
  participant Redis as Shared Redis<br/>atomic user + room counters
  participant Store as Room Store<br/>messages + history + outbox
  participant Bus as Committed Event Bus
  participant Delivery as WebSocket Observer
  participant Metrics as Metrics Observer
  participant Audit as Audit Observer
  participant Mod as Moderator
  participant Commands as Moderation Commands<br/>Hide and Restore
  participant Message as Message Originator<br/>private Memento state

  Sender->>Mediator: M-501 room-blue U-17 authenticated content=Release notes are ready
  Mediator->>Chain: forRoom(room-blue).handle envelope
  Chain->>Redis: atomic increment user and room windows
  Redis-->>Chain: user 7 of 10 room 812 of 1000
  Chain->>Chain: membership and role authorization passes
  Chain->>Chain: room-blue content screen returns ALLOW
  Chain-->>Mediator: ALLOW terminal decision
  Mediator->>Store: TX visible M-501 v1 + accepted outbox room-blue
  Store-->>Mediator: commit room-blue M-501
  Mediator-->>Sender: accepted in 96ms
  Mediator->>Bus: publish MessageAccepted room-blue M-501 after commit
  Bus->>Delivery: notify room-blue members only
  Bus->>Metrics: record accepted with dedupe M-501
  Bus->>Audit: append decision with dedupe M-501
  Mod->>Mediator: HideMessageCommand H-900 room-blue M-501 actor=Mod-8 reason=abuse report
  Mediator->>Commands: execute authenticated MODERATE command
  Commands->>Store: lock room-blue M-501 and require visible v1
  Commands->>Message: createMemento private state at v1
  Message-->>Commands: opaque memento content visible version=1
  Commands->>Store: TX hidden v2 + Hide audit H-900 + outbox
  Store-->>Commands: commit actor reason timestamp preserved
  Commands-->>Mediator: MessageHidden H-900
  Mediator->>Bus: publish committed MessageHidden room-blue M-501 v2
  Bus->>Delivery: hide M-501 for room-blue only
  Bus->>Audit: append hide outcome independently
  Mod->>Mediator: RestoreMessageCommand R-901 hide=H-900 actor=Senior-3 reason=appeal upheld
  Mediator->>Commands: execute authenticated SENIOR_MODERATE command
  Commands->>Store: load H-900 lock same room message require hidden v2
  Commands->>Message: restore opaque memento expected current version=2
  Message-->>Commands: original content and visibility restored at new v3
  Commands->>Store: TX visible v3 + Restore audit R-901 + outbox
  Store-->>Commands: commit separate restore record H-900 unchanged
  Commands-->>Mediator: MessageRestored R-901
  Mediator->>Bus: publish committed MessageRestored room-blue M-501 v3
  Bus->>Delivery: restore M-501 for room-blue only
  Bus->>Audit: append restore outcome independently
  alt Rate limit exceeded
    Sender->>Mediator: M-502 room-blue U-17
    Mediator->>Chain: room-blue screening chain
    Chain->>Redis: atomic increment user and room windows
    Redis-->>Chain: user 11 of 10
    Chain-->>Mediator: REJECT RATE_LIMITED before content screening
    Mediator->>Store: append screened outcome and outbox without visible message
    Mediator-->>Sender: rejected with terminal reason
    Mediator->>Bus: publish MessageScreened room-blue M-502
    Bus->>Metrics: record rejection without room delivery
    Bus->>Audit: append rejection without room delivery
  end
  alt Content screen returns QUARANTINE
    Sender->>Mediator: M-503 room-blue U-17
    Mediator->>Chain: room-blue screening chain
    Chain-->>Mediator: QUARANTINE terminal policy decision
    Mediator->>Store: TX quarantine record and outbox without visible message
    Mediator-->>Sender: quarantined with terminal reason
    Mediator->>Bus: publish MessageScreened room-blue M-503
    Bus->>Audit: append quarantine without room delivery
  end
  alt Non senior restore or wrong room
    Mod->>Mediator: RestoreMessageCommand actor=Mod-8 room=room-green hide=H-900
    Mediator-->>Mod: forbidden or not found before memento restore
  end
```

**Text equivalent, normal path:**

1. The Mediator selects `room-blue`'s chain. Redis atomically increments both shared windows before content screening, and the chain passes membership and role authorization before returning terminal `ALLOW`. It cannot silently fall through.
2. Only the Mediator persists visible `M-501` version `1` and its outbox event in one transaction. After commit it acknowledges the sender and publishes the room-scoped accepted outcome to three independent Observers.
3. `HideMessageCommand H-900` verifies `MODERATE`, locks `(room-blue, M-501)`, and asks the originator for an opaque Memento containing private content, visibility, and source version `1`. One transaction changes visibility to hidden version `2` and appends actor `Mod-8`, reason, and timestamp without deleting content.
4. `RestoreMessageCommand R-901` verifies `SENIOR_MODERATE`, loads exactly `H-900`, and requires current hidden version `2`. The originator restores its own Memento, producing visible version `3` with the original content. A separate restore audit record names `Senior-3`, the reason, and timestamp while `H-900` remains intact.
5. Each moderation outcome is published by the Mediator only after commit. WebSocket delivery targets `room-blue` members, while audit and metrics deduplicate and retry independently without resubmitting anything to the screening chain.

**Failure and alternative behavior:** `M-502` stops at `REJECT RATE_LIMITED` before content screening, and `M-503` stops at explicit `QUARANTINE`. Neither becomes visible nor reaches the WebSocket Observer, although their screening outcomes remain auditable. A WebSocket timeout retries delivery of the same committed event and never reruns Redis counters or content screening. A non-senior restore is forbidden, and a command naming `room-green` cannot load `room-blue`'s `H-900` or apply its Memento elsewhere.

**Worked outcome:** `M-501` is accepted in `96 ms` and routed to room members in `128 ms`, both below the `150 ms` p95 budget. Hide changes `v1 visible → v2 hidden`, and restore changes `v2 hidden → v3 visible` with the original text and both history records preserved. The rejected and quarantined alternatives produce no room delivery. Observer retries cannot create another accepted message or consume rate-limit budget again.

**Constraint-to-rubric evidence:**

| Constraint or decision | Observable evidence |
| --- | --- |
| Central coordination and room isolation | Only the Mediator invokes the chain, store, commands, and event bus. Every lock, event, Memento reference, and WebSocket delivery includes `room-blue`, and the `room-green` restore cannot access it. This is **Coordination boundary** evidence. |
| Atomic limits across four instances and terminal screening | Shared Redis enforces both user and room windows before content screening. `ALLOW`, `REJECT RATE_LIMITED`, and `QUARANTINE` are explicit outcomes, satisfying **Chain behavior** and **Rate limiting**. |
| Independent delivery and audit subscribers | Accepted and moderated events publish after commit. Metrics and audit proceed even when WebSocket delivery fails, and subscriber retries never invoke the Mediator or chain again, satisfying **Observer separation**. |
| Command-based, authorized versioned restoration | `H-900` requires `MODERATE`, while `R-901` requires `SENIOR_MODERATE` and the matching hidden version. The opaque Memento restores only `M-501`, satisfying **Undo authorization**. |
| Complete moderation history | Hide and restore append separate records with their own actor, reason, timestamp, and command ID. Restoration increments to version `3` without deleting `H-900` or later messages, satisfying **Moderation history**. |
| Throughput and routing budget | Room-ID partitioning allows independent mediators to scale across the four instances while shared Redis coordinates counters. The observed `96 ms` accept and `128 ms` room routing fit the 5,000 messages/second design budget. |

## Solution Sketch

> Illustrative pseudocode — not runnable.

```text
ChatMediator.receive(envelope):
  require authenticated sender and existing room membership
  chain = chainFactory.forRoom(envelope.roomId)
  decision = chain.handle(envelope)
    RateLimitHandler:                 # first, before expensive screening
      counters = Redis.atomicIncrement(senderWindow, roomWindow)
      return Reject(RATE_LIMITED) when either budget is exhausted
      otherwise pass to next
    AuthorizationHandler: return Reject(FORBIDDEN) or pass to next
    ContentScreenHandler: return Allow, Reject, or Quarantine with reason

  if decision is Allow:
    message = messageStore.persist(envelope, visible = true)
    publishAfterCommit(MessageAccepted(message, decision.reason))
  else:
    publishAfterCommit(MessageScreened(envelope.id, decision))

moderator.hide(messageId, actor, reason):
  require actor has MODERATE permission
  message = messageStore.lockForModeration(messageId)
  snapshot = message.createMemento()  # private originator state + version
  moderationLog.append(Hide, snapshot, actor, reason, timestamp)
  message.hide()
  publishAfterCommit(MessageHidden(messageId))

moderator.undoHide(moderationEventId, actor, reason):
  require actor has SENIOR_MODERATE permission
  entry = moderationLog.requireHideEvent(moderationEventId)
  entry.message.restore(entry.memento, expectedVersion = entry.version)
  moderationLog.append(Restore, actor, reason, timestamp)

subscribers = [WebSocketRoomObserver, MetricsObserver, AppendOnlyAuditObserver]
subscriber failures are isolated and retried without rerunning the screening chain
```

## Rubric

- **Coordination boundary:** Passes if only the mediator coordinates room submission and outcome publication; fails if participants call screening, storage, and one another directly.
- **Chain behavior:** Passes if each handler documents its stop/pass behavior, all terminal decisions are explicit, and room-specific chains cannot silently fall through.
- **Rate limiting:** Passes if atomic shared counters enforce both user and room limits before content screening across all four instances.
- **Observer separation:** Passes if delivery, metrics, and audit subscribe to committed outcomes and their retries cannot resubmit a message to the chain.
- **Undo authorization:** Passes if restore requires the senior role and restores only the identified hidden message using its own versioned memento.
- **Moderation history:** Passes if hide and restore append separate records with actor, reason, and timestamp, and restoration never deletes the hide event or later user messages.
