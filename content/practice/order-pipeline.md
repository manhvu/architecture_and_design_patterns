# Capstone: Resilient E-Commerce Order Pipeline

## Track

Design-only

## Brief

Your five-person commerce team is replacing a checkout function that mixes order validation, gateway calls, refunds, and customer messaging. Card, wallet, and bank-transfer payments must share one checkout flow, while support staff need an auditable way to refund a captured charge. A recent gateway slowdown caused unchecked retries to duplicate messages and saturate the service. Design the order pipeline so new payment methods and notification channels can be added without rewriting its core flow.

## Constraints

- Card numbers must never enter application logs or storage; a PCI-compliant vault returns single-use tokens.
- Checkout should acknowledge a successfully authorized order within 800 ms at p95, excluding asynchronous notifications.
- Five developers maintain an existing modular JVM application and cannot introduce a new broker this quarter.
- Gateway retries are capped at three attempts with exponential backoff and jitter; every attempt must reuse the payment idempotency key.
- Auditors require the actor, command, outcome, and timestamp for every capture and refund, retained for seven years.

## Required Patterns

- [Builder](../patterns/creational/builder.md) — **WHY:** assembly has ordered steps and cross-field rules; a builder can validate lines, totals, currency, and payment token before producing an immutable order.
- [Strategy](../patterns/behavioral/strategy.md) — **WHY:** card, wallet, and bank transfer are interchangeable payment algorithms behind one contract, with selection kept outside the checkout algorithm.
- [Command](../patterns/behavioral/command.md) — **WHY:** capture and refund become explicit, serializable operations with compensation, actor metadata, and a durable audit history rather than undocumented method calls.
- [Observer](../patterns/behavioral/observer.md) — **WHY:** receipt, analytics, and fraud-review subscribers can react to committed order events without coupling those side effects to payment execution.

## Workflow and Worked Outcome

Start with checkout `O-1042` for customer `C-88`: two `SKU-A` lines at `$40` each and one `SKU-B` at `$20`, for a total of `USD 100`. The client supplies card method, single-use vault token `vlt_1use_9`, and idempotency key `checkout-1042`, never a card number. The capture command is `cmd-cap-1042` with actor `checkout-7`. After capture, support agent `agent-4` requests a `$30` refund for a damaged item.

**How to read this sequence:** the Builder validates and freezes the order before the composition root's registry selects a payment Strategy. The Command Journal owns capture and refund intent and audit records. The payment gateway adapter is the only gateway retry owner. A local transaction commits order state, command outcome, and outbox together, then the Observer bus notifies independently deduplicating subscribers.

```mermaid
sequenceDiagram
  participant Client
  participant Flow as Checkout Flow
  participant Builder as Order Builder
  participant Registry as Strategy Registry
  participant Payment as Card Strategy + Gateway Adapter<br/>only retry owner
  participant Journal as Command Journal
  participant DB as Order DB<br/>journal + outbox
  participant Gateway
  participant Relay as Outbox Relay
  participant Bus as Observer Event Bus
  participant Observers as Receipt Analytics Fraud<br/>independent dedupe
  participant Support

  Client->>Flow: checkout O-1042 USD100 card token=vlt_1use_9 key=checkout-1042
  Flow->>Builder: customer C-88 lines A2 at 40 and B1 at 20 currency USD
  Builder->>Builder: validate lines totals currency token and build immutable order
  Builder-->>Flow: valid order O-1042 total USD100
  Flow->>Registry: select method=card
  Registry-->>Flow: Card Strategy
  Flow->>Journal: executeOnce CaptureCommand cmd-cap-1042 actor=checkout-7
  Journal->>DB: append CaptureRequested actor command timestamp
  Journal->>Payment: authorize USD100 key=checkout-1042
  Payment->>Gateway: attempt 1 of 3 key=checkout-1042
  Gateway-->>Payment: timeout
  Payment->>Payment: exponential backoff with jitter
  Payment->>Gateway: attempt 2 of 3 key=checkout-1042
  Gateway-->>Payment: authorized cap-9
  Payment-->>Journal: capture outcome without independent retry
  Journal->>DB: TX order authorized + CaptureSucceeded + outbox evt-paid-1042
  DB-->>Journal: commit
  Journal-->>Flow: authorized cap-9
  Flow-->>Client: acknowledge O-1042 in 540ms
  Relay->>DB: read unpublished evt-paid-1042
  Relay->>Bus: publish committed OrderPaid O-1042 cap-9
  Bus->>Observers: deliver evt-paid-1042
  Observers->>Observers: dedupe per subscriber without calling payment
  Support->>Journal: executeOnce RefundCommand cmd-ref-1042 original=cap-9 USD30 actor=agent-4
  Journal->>DB: lock cap-9 and verify refundable USD100
  Journal->>Payment: refund USD30 original=cap-9 key=refund-1042-30-v1
  Payment->>Gateway: refund attempt 1 of 3 key=refund-1042-30-v1
  Gateway-->>Payment: refunded ref-6
  Payment-->>Journal: refund outcome
  Journal->>DB: TX refundable USD70 + RefundSucceeded + outbox evt-refund-1042
  DB-->>Journal: commit
  Journal-->>Support: refunded ref-6 with capture history unchanged
  Relay->>DB: read unpublished evt-refund-1042
  Relay->>Bus: publish committed OrderRefunded O-1042 ref-6
  Bus->>Observers: deliver evt-refund-1042 with independent dedupe
  opt Retry exhaustion on a different capture
    Payment->>Gateway: attempts 1 2 and 3 with same key=checkout-1043
    Gateway-->>Payment: final failure after capped backoff and jitter
    Payment-->>Journal: PaymentFailed without observer retry
    Journal->>DB: TX failed audit with no paid order or payment outbox
    Journal-->>Flow: failed capture outcome
    Flow-->>Client: payment failed without success acknowledgement
  end
  opt Invalid order resubmission
    Flow->>Builder: line currency EUR conflicts with order currency USD
    Builder-->>Flow: validation rejection
    Flow-->>Client: reject before strategy selection or gateway call
  end
```

**Text equivalent, normal path:**

1. The Builder checks nonempty lines, recomputes `$40 × 2 + $20 = $100`, verifies one currency and a vault token, and returns an immutable order. A currency mismatch follows the labeled rejection path before registry selection or a gateway call.
2. The registry selects `CardStrategy`, so the checkout flow has no card, wallet, or bank-transfer branches. The journal records `CaptureRequested` with command ID, actor, and timestamp before executing the capture once.
3. The gateway adapter alone performs attempts and backoff. The first attempt times out, and the second succeeds with the same `checkout-1042` key, so the gateway can correlate the retry rather than create another capture.
4. The journal commits `CaptureSucceeded`, authorized order state, and `evt-paid-1042` atomically. Only then can checkout acknowledge at `540 ms` and the relay publish `OrderPaid`. Receipt, analytics, and fraud review each deduplicate that event independently.
5. `RefundCommand` references `cap-9`, verifies that `$100` remains refundable, and uses its own stable refund key. Success appends a compensating record and reduces the refundable balance to `$70` without editing the capture. Its committed refund event follows the same outbox path.

**Failure and alternative behavior:** if all three attempts fail, the adapter stops, the journal records the actor, command, failure, and timestamp, and no paid-order or notification event is committed. Observers never retry gateway calls. A slow or failing receipt subscriber retries only its own delivery and cannot roll back payment. An invalid order never reaches Strategy selection.

**Worked outcome:** `O-1042` is acknowledged as authorized with capture `cap-9` in `540 ms`, before receipt delivery. The timeout causes no second capture because both attempts carry `checkout-1042`. Refund `ref-6` leaves `$70` refundable and adds a new seven-year audit record containing `agent-4`, `cmd-ref-1042`, `RefundSucceeded`, and its timestamp. The original capture record remains intact, and logs contain only `vlt_1use_9` or safe references, never card data.

**Constraint-to-rubric evidence:**

| Constraint or decision | Observable evidence |
| --- | --- |
| Validate before payment and keep variants extensible | The Builder rejects the EUR/USD mismatch before registry or gateway activity, while the registry selects the card algorithm. This is **Order validity** and **Variant ownership** evidence. |
| Cap retries and reuse one idempotency key | Only the gateway adapter executes attempts 1–3 with exponential backoff, jitter, and an unchanged capture or refund key. Neither Command nor Observer retries payment, satisfying **Retry control**. |
| Acknowledge within 800 ms without adding a broker | The `540 ms` response follows the local commit and excludes asynchronous Observer work. The existing JVM application supplies the journal, outbox relay, and event bus, satisfying the latency and **Notification timing** expectations. |
| Preserve capture and refund semantics | The refund references `cap-9`, checks the `$100` balance, and appends compensation rather than rewriting history, satisfying **Refund semantics**. |
| Notify only committed outcomes and isolate subscribers | `evt-paid-1042` and `evt-refund-1042` enter the outbox in their respective transactions, and each subscriber deduplicates independently. A receipt outage cannot repeat capture or roll back the order. |
| Retain audit metadata and exclude card data | Both commands record actor, command, outcome, timestamp, and correlation ID with seven-year retention. Only the single-use token crosses the application boundary, satisfying **Audit and PCI scope**. |

## Solution Sketch

> Illustrative pseudocode — not runnable.

```text
order = OrderBuilder()
  .customer(input.customerId)
  .lines(input.lines)
  .currency(input.currency)
  .paymentToken(input.vaultToken)     # never a card number
  .recalculateTotals()
  .validateOrReject()                 # no payment before this succeeds
  .buildImmutable()

payment = PaymentRegistry.forMethod(order.method)
command = CaptureCommand(order.id, payment, actor, idempotencyKey)

result = CommandJournal.executeOnce(command):
  append(CaptureRequested, actor, timestamp)
  outcome = payment.authorize(order.total, retryPolicy = {
    attempts: 3, backoff: exponential, jitter: full,
    idempotencyKey: command.idempotencyKey
  })
  append(CaptureSucceeded or CaptureFailed, outcome, timestamp)
  commitOrderAndOutboxAtomically(order, outcome)

after commit:
  EventBus.publish(OrderPaid or PaymentFailed)
  subscribers = [ReceiptObserver, AnalyticsObserver, FraudReviewObserver]
  each subscriber consumes independently with its own deduplication key

refund = RefundCommand(originalCaptureId, amount, actor, reason)
refund.compensate():
  require originalCaptureId exists and refundableBalance >= amount
  gateway.refund(originalCaptureId, refund.idempotencyKey)
  appendRefundAudit()                 # compensation never erases capture history
```

## Rubric

- **Order validity:** Passes if the builder rejects missing lines, invalid totals, or currency mismatches before any payment strategy is invoked; fails if gateways receive partially assembled orders.
- **Variant ownership:** Passes if a registry or composition root selects the payment strategy and the order flow contains no card/wallet/bank-transfer branches.
- **Retry control:** Passes if exactly one named payment boundary owns the three-attempt policy, backoff, jitter, and stable idempotency key; fails if observers or commands also retry gateway calls.
- **Refund semantics:** Passes if refund references the original capture, checks the refundable balance, and appends a compensating audit record without deleting or rewriting the capture.
- **Notification timing:** Passes if observers receive only committed outcomes and each subscriber deduplicates delivery independently; fails if a slow subscriber can repeat or roll back payment.
- **Audit and PCI scope:** Passes if the journal records actor, command, outcome, and timestamp while all examples exclude raw card data and retain stable correlation IDs.
