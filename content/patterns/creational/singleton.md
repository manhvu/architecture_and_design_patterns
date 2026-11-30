# Singleton

## Intent

Ensure one shared instance owns a resource and give every caller the same access point to it.

## Motivation

An app writes audit events to a single log file. If each module opens its own
writer, entries interleave, handles leak, and rotation breaks. A single
coordinator that opens the file once and serializes writes removes that drift,
but it only helps if every caller truly reaches the same coordinator.

## Structure

```mermaid
flowchart LR
  CallerA --> GetInstance[Get Instance]
  CallerB --> GetInstance
  GetInstance --> Sole[The One Instance]
  Sole --> Resource[(Shared Resource)]
```

- Client callers — request the instance instead of building their own.
- Get Instance — single access point that creates once and returns the same handle.
- The One Instance — holds shared state and guards it.
- Shared Resource — file, registry, or connection pool behind the instance.

Adaptation note: in Elixir prefer a named GenServer or application config over
a Java-style static holder; the lesson is single ownership, not a keyword.

## Consequences

- Benefit: one place controls lifecycle, cleanup, and ordering of a shared resource.
- Cost: global reach hides dependencies, complicates tests, and invites overuse for things that should be passed explicitly.

## When to Use / When Not to Use

Use when:
- Exactly one coordinator must exist (log writer, ID allocator, device handle).

Avoid when:
- Callers could receive the dependency directly, tests need isolation, or lifetime differs per request.

## Examples

- `examples/elixir/singleton/`
- `examples/dart/singleton/`
- `examples/go/singleton/`
- `examples/rust/singleton/`

Expected outcome: two requests for the instance return the same identity and one write counter reaches 2.

## Anti-pattern / Failure Mode

- Misuse: A singleton as a global grab-bag for unrelated state.
- Review signal: Tests that must reset global state between cases, or order-dependent suites.
- See [depth](depth/singleton.md) for edge cases and failure walkthrough.

## Related

- [Factory Method](factory-method.md) — one shared owner vs one product kind per creator.
- [Test Isolation](../../principles/testing.md#74-test-isolation-principle) — singletons fight isolation; prefer injection.
- [Dependency Inversion](../../principles/solid.md#5-dependency-inversion-principle-dip) — depend on an abstraction, not the shared instance.

## Exercise

Add a `reset` operation that clears the counter. Decide who may call it and document why it stays test-only.

## Self-check

- How do you prove two callers share one instance? <details><summary>Answer</summary>Compare identity (same pid, same object hash, pointer equality, or `Once` address) and observe shared counter.</details>
- Why is Singleton risky in tests? <details><summary>Answer</summary>Shared mutable state leaks between tests unless reset or injected.</details>
- What is the Elixir-idiomatic alternative? <details><summary>Answer</summary>A named GenServer or supervised process registered once, not a static field.</details>
