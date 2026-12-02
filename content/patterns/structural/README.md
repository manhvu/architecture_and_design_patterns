# Structural Patterns

> Part of the unified study index: [Home](../../../index.md) · canonical comparisons in [selection guide](../../../guides/selection.md#1-patterns).

Structural patterns explain how objects and classes connect into larger assemblies. The central question is not “which wrapper name fits?” but **which dependency, representation, or access cost must be isolated without changing the caller's contract**.

## Before you start

Understand interfaces, composition, and delegation. For each lesson, draw the caller's expected contract first, then identify whether the pattern translates an interface, separates variation axes, forms a tree, adds a responsibility, simplifies a subsystem, shares state, or intercepts access.

## Suggested study order

1. [Adapter](adapter.md) — translate an existing interface into the contract a caller already expects.
2. [Facade](facade.md) — expose one use-case-oriented entry point over several subsystem calls.
3. [Proxy](proxy.md) — keep the same contract while intercepting lazy loading, caching, or access checks.
4. [Decorator](decorator.md) — compose additional responsibilities around an object without changing its interface.
5. [Composite](composite.md) — treat leaves and groups uniformly while making recursive traversal explicit.
6. [Bridge](bridge.md) — separate abstraction and implementation when both need independent variation.
7. [Flyweight](flyweight.md) — share intrinsic state and externalize contextual state to reduce memory pressure.

## Compare by responsibility

- **Adapter versus Facade versus Proxy:** Adapter makes an incompatible contract usable, Facade makes a subsystem easier to drive, and Proxy keeps the original contract while controlling access.
- **Decorator versus Proxy:** Decorator's purpose is added behavior, often in several layers; Proxy's purpose is mediation of access to a represented object.
- **Composite versus Decorator:** Composite forms part-whole trees; Decorator forms a chain that adds responsibilities to one wrapped contract.
- **Bridge versus Adapter:** Bridge is designed up front around two variation axes; Adapter reconciles an existing mismatch.

Use the [canonical confused-pair comparisons](../../../guides/selection.md#confused-pairs) before choosing. Do not introduce a structural layer solely to mirror another layer's name: each wrapper must own a distinct translation, composition, sharing, or access decision.
