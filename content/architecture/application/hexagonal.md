# Hexagonal Architecture

## Intent

Isolate core business logic in the center and reach everything outside it — UI, databases, external APIs — only through explicit ports (interfaces) with adapters on each side.

## When It Helps

- Business rules matter more than any single framework, database, or delivery mechanism.
- You need to swap infrastructure (e.g. change database vendor, add a CLI beside the web UI) without rewriting logic.
- Tests should drive the core through ports using fake adapters instead of booting real infrastructure.

## Structure

```mermaid
flowchart LR
  subgraph Outside["Outside world"]
    UI["Web UI"]
    DB[("Database")]
    API["External API"]
  end
  subgraph Hexagon["Application"]
    PA["Driving adapters<br/>(controllers, CLI)"] --> PI[["Driving ports<br/>(use-case interfaces)"]]
    PI --> CORE(["Core logic"])
    CORE --> PO[["Driven ports<br/>(storage / notify interfaces)"]]
    PO --> DA["Driven adapters<br/>(SQL repo, HTTP client)"]
  end
  UI --> PA
  DA --> DB
  DA --> API
```

## Rules

1. Core logic depends only on port interfaces it defines; it never imports an adapter, framework, or driver directly.
2. All inbound calls (UI, CLI, tests) enter through driving ports and their adapters.
3. All outbound calls (persistence, messaging, third-party APIs) leave through driven ports and their adapters.
4. Swapping an adapter (e.g. in-memory store for a SQL store) must not require changes to the core.

## Illustrative Snippet

> Illustrative pseudocode — not runnable.

```text
# sketch of the port / adapter boundary

port OrderStore:            # driven port, defined by the core
  function save(order) -> id

core OrderService(store: OrderStore):
  function place(items):
    order = build_order(items)   # pure logic, no SQL here
    return store.save(order)      # talks only to the port

adapter SqlOrderStore implements OrderStore:   # driven adapter
  function save(order):
    return database.insert("orders", order)

adapter InMemoryOrderStore implements OrderStore:  # test adapter
  function save(order):
    return fake_list.append(order)
```

## Trade-offs

- Benefit: business logic stays independent of frameworks and infrastructure, so adapters are swappable and the core is easy to test.
- Cost: more interfaces and adapter classes than plain layering, which can feel like ceremony for simple CRUD apps.

## When to Use / When Not to Use

Use when:
- Core logic must run with swapped UI/DB/providers or with in-memory fakes.

Avoid when:
- Single fixed stack with no swap need — Layered is simpler.

## Anti-pattern / Failure Mode

- Misuse: Ports defined per adapter instead of per domain need, leaking infrastructure into the core.
- Review signal: Core importing adapter packages.
- See [depth](depth/hexagonal.md) for failure walkthrough and edge cases.

## Related Patterns

- [Onion](onion.md) — same inward-dependency spirit with the domain model at the center instead of ports.
- [Clean](clean.md) — same isolation goal with stricter concentric rings around entities and use cases.
- [Layered](layered.md) — simpler stacked alternative when you do not need swappable adapters.
- [Test Isolation](../../principles/testing.md#74-test-isolation-principle) — ports make fakes trivial.
- [Modular Monolith Orders](../../practice/modular-monolith-orders.md) — hexagonal boundaries inside one deployable.
