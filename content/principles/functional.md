# Functional Programming Principles

## 93. Immutability

**Definition.** Treat existing values as unchanged and represent updates as new values, making state transitions explicit rather than modifying shared data in place.

**Rationale.** If one code path mutates a value that another path is reading, behavior depends on timing and call order. Immutable snapshots give each computation a stable input; the trade-off is allocation or the need for persistent data structures when updates are large and frequent.

**Example.** Before, adding an item to shared `cart` changed the same list held by an in-progress discount calculation, so its printed total depended on execution order. After `updated_cart = append(cart, item)` returns a new list, the original two-item snapshot still produces the original discount while `updated_cart` has three items; a concurrent reader never observes a half-applied append.

**Anti-pattern / failure mode.** Mutating nested objects inside a supposedly copied value, or making defensive deep copies everywhere without measuring cost. Review signal: tests pass only in one call order, shared inputs change after a callee returns, or update hotspots allocate excessively.

**Related.** [Pure Functions](#94-pure-functions), [Side Effect Isolation](#99-side-effect-isolation), [Recursion over Mutable Iteration](#100-recursion-over-mutable-iteration).

## 94. Pure Functions

**Definition.** Compute output only from explicit inputs without observable side effects, so identical inputs produce identical outputs and callers control when effects occur.

**Rationale.** Purity removes hidden dependencies on clocks, databases, globals, and random generators. That makes evaluation deterministic and tests require values rather than mocked infrastructure; effects are not eliminated, but passed in as data or moved to a caller.

**Example.** Before, `total(subtotal)` read a mutable global tax rate and wrote a log, so the same `100` could yield different totals and tests needed global setup. After changing the decision to `total(subtotal, tax_rate)`, `total(100, 0.2)` returns `120` on every call and performs no I/O; the caller supplies the rate and handles logging separately, so a failed log cannot alter arithmetic.

**Anti-pattern / failure mode.** Reading configuration, time, or randomness inside a function presented as deterministic, or mutating an argument as an invisible output. Review signal: repeated calls with equal arguments disagree or unit tests require network, clock, and logging mocks.

**Related.** [Referential Transparency](#95-referential-transparency), [Function Composition](#96-function-composition), [Side Effect Isolation](#99-side-effect-isolation).

## 95. Referential Transparency

**Definition.** Permit an expression to be replaced by its result without changing program behavior, enabling substitution, caching, and reordering within the same semantics.

**Rationale.** Substitution is safe only when evaluation has no hidden input or effect. This turns refactoring into equational reasoning: a repeated pure calculation can be computed once and reused, whereas repeating a read or write can change the answer or perform the effect twice.

**Example.** Before, `discount(user)` read the current time; replacing two calls with one saved result changed eligibility across midnight. After making time explicit in `discount(user, now)`, evaluating `discount(user, noon)` once and substituting its `15` result at both call sites preserves the same total and performs no extra lookup; caching that result is valid for the same explicit inputs.

**Anti-pattern / failure mode.** Memoizing or inlining expressions that read mutable state, perform I/O, or depend on evaluation count. Review signal: extracting a repeated expression into a variable changes output, timing, or the number of external effects.

**Related.** [Pure Functions](#94-pure-functions), [Immutability](#93-immutability), [Function Composition](#96-function-composition).

## 96. Function Composition

**Definition.** Build behavior by connecting functions whose outputs satisfy the next function's input contract, while keeping validation and effect boundaries explicit.

**Rationale.** Named stages make data transformation and failure propagation traceable. Composition replaces a monolith with separately testable decisions, but it does not make a stage pure: an I/O-bearing stage remains an effect wherever it is placed.

**Example.** Before, `checkout` mixed parsing, validation, pricing, and storage, and malformed input could reach the database branch. After composing `parse -> validate -> price -> make_order_plan`, invalid input returns validation errors before a plan exists; valid input yields a deterministic `OrderPlan(total: 42)`, and a separate shell stores that plan once, making the no-effect invalid path directly testable.

**Anti-pattern / failure mode.** Composing functions with incompatible implicit types, hiding I/O deep inside a pipeline, or creating a long chain whose intermediate values and errors cannot be inspected. Review signal: debugging requires reconstructing unnamed stages or invalid input still triggers external calls.

**Related.** [Higher-Order Functions](#97-higher-order-functions), [Declarative Programming](#98-declarative-programming), [Side Effect Isolation](#99-side-effect-isolation).

## 97. Higher-Order Functions

**Definition.** Accept functions as arguments or return them as values so a general operation can parameterize a specific behavior.

**Rationale.** Traversal, error handling, and resource management often stay constant while the action changes. Passing that action removes duplicated control flow and gives the caller an explicit extension point; excessive abstraction can instead hide simple business rules.

**Example.** Before, separate loops trimmed product names, uppercased labels, and prefixed SKU values, and a new transformation required copying the loop again. After using `map(transform, values)`, the same traversal applies `trim` to `[" A ", "B "]` and returns `["A", "B"]`; passing a different pure function changes only the transformation, not iteration or empty-list behavior.

**Anti-pattern / failure mode.** Nesting anonymous callbacks until data flow is opaque, passing an effectful function where callers assume pure mapping, or abstracting two unlike loops solely to remove lines. Review signal: near-identical loops persist alongside generic helpers whose behavior cannot be predicted at call sites.

**Related.** [Function Composition](#96-function-composition), [Declarative Programming](#98-declarative-programming), [Recursion over Mutable Iteration](#100-recursion-over-mutable-iteration).

## 98. Declarative Programming

**Definition.** State the desired result and constraints rather than prescribing each execution step, leaving execution strategy to an interpreter, planner, or runtime.

**Rationale.** Separating intent from mechanism lets the runtime optimize traversal, indexing, or scheduling without changing business meaning. The abstraction still requires inspection: a concise declaration can produce a poor plan or ambiguous semantics if its constraints are misunderstood.

**Example.** Before, application loops selected active users and sorted their names manually, and adding an index could not remove that traversal code. After declaring `SELECT name FROM users WHERE active ORDER BY name`, the database uses an appropriate index and returns the same ordered names without the application managing loop state; a query-plan check then reveals whether the declared result still meets the latency budget.

**Anti-pattern / failure mode.** Assuming declarative automatically means efficient or side-effect free, or over-specifying execution order when no semantic dependency requires it. Review signal: unreadable nested declarations, unexamined query plans, or hidden writes in an expression presented as a simple query.

**Related.** [Function Composition](#96-function-composition), [Higher-Order Functions](#97-higher-order-functions), [Side Effect Isolation](#99-side-effect-isolation).

## 99. Side Effect Isolation

**Definition.** Keep deterministic decisions in a pure core and perform I/O, mutation, and other effects in an explicit outer boundary that interprets the core's result.

**Rationale.** When business branches directly invoke databases or networks, testing a decision also executes infrastructure and failures leave its outcome ambiguous. Returning a decision value first makes branches replayable; the shell still owns timeouts, idempotency, transactions, and failure reporting because isolating an effect does not make it reversible.

**Example.** Before, `place_order` calculated totals and called payment and database services inside validation branches, so invalid-input tests needed network mocks and a timeout obscured which effects occurred. After pure `plan_order(cart, prices, inventory)` returns either errors or one `OrderPlan`, invalid input returns without any external call; for a valid plan, the effect shell performs explicitly ordered, idempotent operations and reports an uncertain commit rather than silently retrying a charge.

**Anti-pattern / failure mode.** Calling the architecture pure while the shell hides unbounded retries or non-idempotent writes, or splitting one required transaction into independent effects. Review signal: domain tests require live infrastructure and operators cannot tell which external operations ran after a failure.

**How to read the side-effect pipeline:** the pure core returns data, not executed effects. Only the valid branch crosses the effect boundary; the invalid branch ends with a response and no I/O.

```mermaid
flowchart LR
  Input["Cart, prices, inventory"] --> Core["Pure plan_order<br/>returns errors or OrderPlan; no I/O"]
  Core --> Valid{"Valid order plan?"}
  Valid -->|No| Reject["Return validation errors<br/>zero external effects"]
  Valid -->|Yes| Shell["Effect boundary<br/>interpret one OrderPlan"]
  Shell --> Effects["Ordered idempotent I/O<br/>transactions and timeouts"]
  Effects --> Outcome["Return receipt or explicit<br/>committed, failed, or uncertain outcome"]
```

**Caption and text equivalent.** Inputs enter `plan_order`, which deterministically returns validation errors or an `OrderPlan`. Errors go directly to the response with no effects; a valid plan reaches the shell, which alone performs controlled I/O and exposes whether the outcome committed, failed, or remains uncertain.

**Related.** [Pure Functions](#94-pure-functions), [Immutability](#93-immutability), [Function Composition](#96-function-composition), [Hexagonal Architecture](../architecture/application/hexagonal.md) for application and adapter boundaries.

## 100. Recursion over Mutable Iteration

**Definition.** Express traversal through recursion or immutable operations such as `map`, `filter`, and `reduce` when that makes progression and accumulated values clearer than mutable loop state.

**Rationale.** Manual indexes and accumulators expose termination and update order to every branch. Functional traversal gives those mechanics to one operation, while recursion makes the base case and next state explicit; large inputs may still require tail calls, streaming, or an iterative implementation to bound memory.

**Example.** Before, a loop over `[12, 8, 5]` used `i <= length` and a shared `total`, raising an index error after partially updating that total. After `reduce((acc, n) -> acc + n, 0, [12, 8, 5])`, the traversal controls termination and returns `25` without modifying the input or exposing a partial accumulator; a deeply recursive equivalent is replaced by a stack-safe reduction for large collections.

**Anti-pattern / failure mode.** Replacing a clear loop with obscure recursion, ignoring stack or lazy-evaluation growth, or hiding mutation inside the reducer. Review signal: off-by-one errors and partially updated totals in loops, or stack exhaustion and retained memory in functional traversals.

**Related.** [Immutability](#93-immutability), [Higher-Order Functions](#97-higher-order-functions), [Pure Functions](#94-pure-functions).
