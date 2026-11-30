# Design Patterns Study Resource

Original study notes and runnable examples for all 23 GoF patterns in Elixir, Dart, Go, and Rust.

> Inspiration: refactoring.guru catalog and GeeksforGeeks catalog (coverage only — all prose, diagrams, and code here are original). See [CONTRIBUTING](guides/CONTRIBUTING.md).

## Layout

- `content/` — all study content, grouped below:
  - `content/patterns/` — per-pattern study pages grouped by category.
  - `content/architecture/` — architecture patterns tutorial: application vs system tracks.
  - `content/principles/` — [engineering principles index](content/principles/README.md) (110 principles across 11 categories).
  - `content/practice/` — [capstone exercises](content/practice/README.md) combining multiple patterns.
- `examples/elixir|dart|go|rust/<pattern>/` — one runnable scenario per pattern per language.
- `guides/` — [selection guide](guides/selection.md), [contributing](guides/CONTRIBUTING.md), [github pages](guides/github-pages.md).
- `content/patterns/*/depth/` and `content/architecture/*/depth/` — per-pattern depth layer (basic → complex → anti-pattern / failure modes).

## Creational (5)

- [Factory Method](patterns/creational/factory-method.md) — one flow, creators pick the product.
- [Abstract Factory](patterns/creational/abstract-factory.md) — matching family from one doorway.
- [Builder](patterns/creational/builder.md) — steps plus final check.
- [Prototype](patterns/creational/prototype.md) — clone then tweak.
- [Singleton](patterns/creational/singleton.md) — one shared owner.
- Overview: [Creational](patterns/creational/README.md)
- Depth: [factory-method](patterns/creational/depth/factory-method.md) · [abstract-factory](patterns/creational/depth/abstract-factory.md) · [builder](patterns/creational/depth/builder.md) · [prototype](patterns/creational/depth/prototype.md) · [singleton](patterns/creational/depth/singleton.md)

## Structural (7)

- [Adapter](patterns/structural/adapter.md) — fit an old interface to a new contract.
- [Bridge](patterns/structural/bridge.md) — vary abstraction and implementation separately.
- [Composite](patterns/structural/composite.md) — trees of wholes and parts.
- [Decorator](patterns/structural/decorator.md) — add duties at runtime.
- [Facade](patterns/structural/facade.md) — one simple call for a subsystem.
- [Flyweight](patterns/structural/flyweight.md) — share small repeatable state.
- [Proxy](patterns/structural/proxy.md) — guard, cache, or defer access.
- Overview: [Structural](patterns/structural/README.md)
- Depth: [adapter](patterns/structural/depth/adapter.md) · [bridge](patterns/structural/depth/bridge.md) · [composite](patterns/structural/depth/composite.md) · [decorator](patterns/structural/depth/decorator.md) · [facade](patterns/structural/depth/facade.md) · [flyweight](patterns/structural/depth/flyweight.md) · [proxy](patterns/structural/depth/proxy.md)

## Behavioral (11)

- [Chain of Responsibility](patterns/behavioral/chain-of-responsibility.md) — pass the request along.
- [Command](patterns/behavioral/command.md) — requests as objects with undo.
- [Interpreter](patterns/behavioral/interpreter.md) — evaluate a tiny language.
- [Iterator](patterns/behavioral/iterator.md) — walk without exposing storage.
- [Mediator](patterns/behavioral/mediator.md) — peers talk through a hub.
- [Memento](patterns/behavioral/memento.md) — snapshot and restore.
- [Observer](patterns/behavioral/observer.md) — broadcast to followers.
- [State](patterns/behavioral/state.md) — behavior follows status.
- [Strategy](patterns/behavioral/strategy.md) — swappable single step.
- [Template Method](patterns/behavioral/template-method.md) — fixed skeleton, varying step.
- [Visitor](patterns/behavioral/visitor.md) — new ops over a structure.
- Overview: [Behavioral](patterns/behavioral/README.md)
- Depth: [chain-of-responsibility](patterns/behavioral/depth/chain-of-responsibility.md) · [command](patterns/behavioral/depth/command.md) · [interpreter](patterns/behavioral/depth/interpreter.md) · [iterator](patterns/behavioral/depth/iterator.md) · [mediator](patterns/behavioral/depth/mediator.md) · [memento](patterns/behavioral/depth/memento.md) · [observer](patterns/behavioral/depth/observer.md) · [state](patterns/behavioral/depth/state.md) · [strategy](patterns/behavioral/depth/strategy.md) · [template-method](patterns/behavioral/depth/template-method.md) · [visitor](patterns/behavioral/depth/visitor.md)

## Suggested study order

1. Strategy, Observer, Factory Method — core vocabulary.
2. Decorator, Adapter, Facade, Command, State.
3. Builder, Abstract Factory, Composite, Iterator, Template Method.
4. Singleton, Bridge, Proxy, Chain of Responsibility, Mediator.
5. Prototype, Flyweight, Memento, Interpreter, Visitor.

## Running examples

Quick ways (from repo root):

```sh
./run.sh elixir strategy          # or dart / go / rust
./run.sh all                      # run all 92 examples
make run LANG=elixir PATTERN=strategy
make run-all
```

Or manually:

- Elixir: `cd examples/elixir/strategy && elixir main.exs`
- Dart: `cd examples/dart/strategy && dart main.dart`
- Go: `cd examples/go/strategy && go run main.go`
- Rust: `cd examples/rust/strategy && cargo run --quiet`

Each pattern folder has the same scenario in all four languages.
