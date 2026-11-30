# Pattern Selection Guide

Start from your problem, then narrow to 2-3 candidates.

## By problem type

- Need to create objects without naming exact classes?
  - One product kind varies → [Factory Method](../patterns/creational/factory-method.md)
  - Whole family must match → [Abstract Factory](../patterns/creational/abstract-factory.md)
  - Complex object built in steps → [Builder](../patterns/creational/builder.md)
  - Many similar copies → [Prototype](../patterns/creational/prototype.md)
  - Exactly one shared owner → [Singleton](../patterns/creational/singleton.md)

- Need to fit pieces together?
  - Incompatible interfaces → [Adapter](../patterns/structural/adapter.md)
  - Abstraction vs implementation vary separately → [Bridge](../patterns/structural/bridge.md)
  - Tree of wholes and parts → [Composite](../patterns/structural/composite.md)
  - Add responsibilities at runtime → [Decorator](../patterns/structural/decorator.md)
  - Simplify a subsystem → [Facade](../patterns/structural/facade.md)
  - Many similar small objects → [Flyweight](../patterns/structural/flyweight.md)
  - Control access or defer cost → [Proxy](../patterns/structural/proxy.md)

- Need to organize behavior?
  - Pass request along a chain → [Chain of Responsibility](../patterns/behavioral/chain-of-responsibility.md)
  - Turn requests into objects with undo → [Command](../patterns/behavioral/command.md)
  - Tiny language to evaluate → [Interpreter](../patterns/behavioral/interpreter.md)
  - Walk a collection without exposing it → [Iterator](../patterns/behavioral/iterator.md)
  - Route chat between peers → [Mediator](../patterns/behavioral/mediator.md)
  - Snapshot and restore → [Memento](../patterns/behavioral/memento.md)
  - Broadcast change to followers → [Observer](../patterns/behavioral/observer.md)
  - Behavior follows internal status → [State](../patterns/behavioral/state.md)
  - Swap one swappable step → [Strategy](../patterns/behavioral/strategy.md)
  - Fixed skeleton, varying steps → [Template Method](../patterns/behavioral/template-method.md)
  - Add operations over a structure → [Visitor](../patterns/behavioral/visitor.md)

## Confused pairs

### Factory Method vs Abstract Factory vs Builder

| Question | Answer |
|---|---|
| How many kinds per call? | Factory Method: one. Abstract Factory: a family. Builder: one complex object over steps. |
| When to choose Factory Method? | One flow, product kind varies. |
| When to choose Abstract Factory? | Parts must match (theme, platform). |
| When to choose Builder? | Assembly needs order + validation. |

### Adapter vs Facade vs Proxy

| Question | Answer |
|---|---|
| What problem? | Adapter: wrong interface. Facade: too complex. Proxy: control access. |
| When Adapter? | Wrap one existing type to fit a new contract. |
| When Facade? | One simple call drives many subsystem calls. |
| When Proxy? | Same interface, but lazy, cached, or guarded. |

### Strategy vs State vs Template Method

| Question | Answer |
|---|---|
| Who picks the variant? | Strategy: caller injects. State: object transitions itself. Template Method: subclass fills a step. |
| When Strategy? | Runtime choice among peer algorithms. |
| When State? | Behavior must track status lifecycle. |
| When Template Method? | Skeleton fixed, one step varies by subclass. |
