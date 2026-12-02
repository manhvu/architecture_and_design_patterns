# Pattern Page Template (Shared Explanation Shape)

Every file under `patterns/<category>/<pattern>.md` MUST follow this order. Write all prose, diagrams, and examples from scratch. See `content/MAPPING.md` for single-source rules and `guides/selection.md` for the canonical chooser.

## Intent

One or two sentences naming the problem, the varying responsibility, and the mechanism that isolates it. Avoid a synonym-only definition.

## Motivation

A small concrete scenario (3–6 sentences). Name the starting input or actor, the pain without the pattern, and the observable consequence of that pain. Explain how the pattern changes the decision or dependency rather than merely saying it “improves flexibility.”

## Structure

Provide an original labeled structural diagram. Use conservative Mermaid (`flowchart`, simple class relations) or ASCII. State the lesson before the block, label non-obvious arrows, and identify the caller, abstraction, and concrete participants.

Example:

**How to read:** the composition root selects a payment variant; `Order` depends only on the common contract.

```mermaid
flowchart LR
  Root["Composition root"] -->|injects selected variant| Order["Order<br/>context"]
  Order -->|pay through contract| PayMethod["PayMethod<br/>strategy"]
  Card["CardPay"] -->|implements| PayMethod
  Cash["CashPay"] -->|implements| PayMethod
```

List responsibilities using the same names as the diagram:
- **Composition root** — owns validated variant selection.
- **Context (`Order`)** — owns the stable workflow and delegation point.
- **Strategy (`PayMethod`)** — defines compatible inputs, outputs, and failure semantics.
- **Concrete strategies** — implement the varying mechanism without changing the context.

## Consequences

Include at least one benefit, one cost, and one boundary condition. Explain the mechanism behind each rather than listing generic “flexibility” or “complexity.”

## Basic Recap

Synthesize the lesson in 3–5 sentences: which workflow stays stable, which decision moves where, and which neighboring pattern solves a different problem. Do not repeat Intent or the role list verbatim.

## Complex Scenario

Use a work-like situation with:

- Starting conditions, actors, and one concrete input whose outcome can be traced.
- An explicit role-mapping handoff when it differs from the introductory scenario.
- A behavioral Mermaid view (`sequenceDiagram`, `stateDiagram-v2`, or a decision flow) showing trigger, ordered interactions, result, and one alternative/failure path.
- A numbered prose walkthrough corresponding to the visual, plus at least two edge cases.
- A language-agnostic, non-runnable pseudocode sketch whose names match the visual.

Example behavioral view:

```mermaid
sequenceDiagram
  participant Customer
  participant Order
  participant CardPay
  participant Gateway
  Customer->>Order: checkout(total=100, method=card)
  Order->>CardPay: authorize(100)
  CardPay->>Gateway: charge(token, 100)
  alt Gateway approves
    Gateway-->>CardPay: receipt
    CardPay-->>Order: success(receipt)
    Order-->>Customer: confirmed
  else Gateway declines or times out
    Gateway--xCardPay: no confirmed receipt
    CardPay-->>Order: declined_or_retryable_failure
    Order-->>Customer: not confirmed — no success claimed
  end
```

Add a caption and prose explaining the alternative, including whether a retry is safe and how the caller learns the outcome.

## When to Use / When Not to Use

Use when:
- Name the constraints and expected variants that justify indirection.

Avoid when:
- Name the simpler direct alternative and the point at which it becomes insufficient.
- Contrast at least one plausible neighboring pattern where confusion is likely.

## Examples

Links to runnable code (same scenario, four languages):

- `examples/elixir/<pattern>/`
- `examples/dart/<pattern>/`
- `examples/go/<pattern>/`
- `examples/rust/<pattern>/`

Expected outcome: describe the behavioral checkpoints each implementation proves. Use exact line counts only when all four outputs genuinely share them.

## Anti-pattern / Failure Mode

Begin with one short misuse and review-signal pair for quick scanning. Follow with expanded guidance that adds new information—unsafe edge behavior, contract drift, operational risks, and review tests—rather than paraphrasing the short pair.

## Related

Link 2–4 neighbors: at least one same-pillar pattern and one cross-pillar page. Explain how they differ or combine; never leave plain-text-only references.

## Exercise

Ask the reader to extend or break the runnable example, change a constraint, and verify an observable outcome. Include one failure or comparison case, not only a happy-path addition.

## Self-check

Ask 2–3 reasoning questions about selection, trade-offs, or failure behavior. Put answers in `<details>` blocks; avoid definition-recall-only questions.
