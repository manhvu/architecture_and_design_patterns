# Factory Method

## Intent

Let a parent define the steps of making something while children decide which exact kind to produce.

## Motivation

A notifier sends alerts, but the channel varies: email needs an SMTP client,
SMS needs a carrier gateway. If the alert code news up concrete senders, every
new channel edits it. Factory Method keeps the alert flow fixed and pushes the
"which sender" choice into small creator units — one per channel.

## Structure

```mermaid
flowchart LR
  App[Alert App] --> Creator[Notifier Creator]
  Creator --> EmailCreator[Email Notifier Creator]
  Creator --> SmsCreator[SMS Notifier Creator]
  EmailCreator --> EmailSender[Email Sender]
  SmsCreator --> SmsSender[SMS Sender]
```

- Creator — declares the factory step and owns the alert flow.
- Concrete creators — Email/SMS creators that return their sender.
- Products — EmailSender, SmsSender with a shared send step.

## Consequences

- Benefit: adding a channel adds a creator, never edits the alert flow.
- Cost: one creator type per product; simple one-off creation becomes heavier.

## When to Use / When Not to Use

Use when:
- One flow works with several product kinds chosen at runtime or config time.

Avoid when:
- The product kind never varies or construction is a single `new` with no flow around it.

## Examples

- `examples/elixir/factory-method/`
- `examples/dart/factory-method/`
- `examples/go/factory-method/`
- `examples/rust/factory-method/`

Expected outcome: sending via email then SMS prints two lines naming each channel.

## Exercise

Add a push-notification creator without touching the alert flow. Show the two-line output.

## Self-check

- Who decides the concrete kind? <details><summary>Answer</summary>The concrete creator — the app asks the creator, never news the product directly.</details>
- Factory Method vs Abstract Factory? <details><summary>Answer</summary>Factory Method makes one product kind per creator; Abstract Factory makes families of related products.</details>
