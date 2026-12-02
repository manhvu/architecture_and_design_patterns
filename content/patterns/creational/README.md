# Creational Patterns

> Part of the unified study index: [Home](../../../index.md) · canonical comparisons in [selection guide](../../../guides/selection.md#1-patterns).

Creational patterns separate **how a caller receives an object** from **how that object is chosen, assembled, copied, or shared**. Use them when construction rules are becoming a distraction in business code—not merely whenever `new` appears.

## Before you start

Understand composition, interfaces, and dependency injection. As you read, distinguish three ownership decisions: who selects the concrete type, who controls assembly order, and who owns the resulting instance's lifetime.

**How to read the router:** start with the construction pressure, then open the linked lesson and check its avoid conditions. The router narrows candidates; it does not replace the full comparison in the selection guide.

```mermaid
flowchart TD
  Start["What makes construction difficult?"] --> Choice{"What varies or must be controlled?"}
  Choice -->|One product kind behind one creation flow| FM["Factory Method<br/>defer product selection"]
  Choice -->|Several parts must be compatible| AF["Abstract Factory<br/>provide a matching family"]
  Choice -->|Assembly order and validation matter| B["Builder<br/>accumulate then validate"]
  Choice -->|A configured instance is expensive to recreate| P["Prototype<br/>clone and adjust"]
  Choice -->|One owner must coordinate shared lifetime| S["Singleton<br/>centralize the shared instance"]
```

## Suggested study order

1. [Factory Method](factory-method.md) — one flow defers which product kind to create.
2. [Abstract Factory](abstract-factory.md) — one creation contract supplies a compatible family of parts.
3. [Builder](builder.md) — ordered assembly and cross-field validation precede one valid result.
4. [Prototype](prototype.md) — clone a configured exemplar while making copy depth and identity explicit.
5. [Singleton](singleton.md) — centralize one shared owner, then examine its concurrency and testability costs.

Start with Factory Method and Builder to compare **selection** with **assembly**. Add Abstract Factory only when family compatibility is a real constraint, Prototype when copying has clear semantics, and Singleton after considering a plainly injected shared dependency instead.
