# Interpreter

## Intent

Represent the sentences of a small, bounded language as composable expression objects with a shared evaluation contract. Terminal expressions read constants or context values, and nonterminal expressions recursively combine child results.

## Motivation

A settings page lets a power user evaluate `3 + x`, where `x` comes from the current session. Handling that input with string splitting and branches for each operator becomes fragile as soon as `3 + x * 2` introduces nesting and precedence. The observable cost is that every new rule forces changes across parsing and evaluation code, with inconsistent treatment of malformed input.

Interpreter gives numbers, variables, and operators one expression contract. A parser assembles those pieces into a tree, and the client asks only the root to evaluate against a context. Evaluation therefore follows the structure of the input, while new grammar rules remain localized to new expression types and parser support.

## Structure

**How to read this diagram:** the client uses a parser to assemble the expression abstraction, then evaluates the resulting tree against a context. Number and variable nodes are leaves; `AddExpression` is a nonterminal that depends on child expressions through the same contract.

```mermaid
flowchart LR
  Client["Settings client<br/>caller"] -->|assembles tree| Parser["Parser<br/>grammar input"]
  Parser -->|builds| Expression["Expression<br/>evaluate contract"]
  Number["NumberExpression<br/>terminal"] -->|implements| Expression
  Variable["VariableExpression<br/>terminal"] -->|implements| Expression
  Add["AddExpression<br/>nonterminal"] -->|implements| Expression
  Add -->|left and right children| Expression
  Client -->|supplies variable values| Context["Context<br/>x = 4"]
  Client -->|evaluates root with context| Expression
```

- **Settings client (caller)** — supplies rule text and context, then consumes a value or a validation error.
- **Parser** — converts grammar input into expression objects and rejects malformed syntax before evaluation.
- **Expression** — defines evaluation inputs, outputs, and error behavior shared by every node.
- **NumberExpression and VariableExpression (terminals)** — return a constant or read a binding without child nodes.
- **AddExpression (nonterminal)** — evaluates its children and combines their results according to one grammar rule.
- **Context** — holds per-evaluation variable bindings separately from the reusable expression tree.

## Consequences

- **Benefit:** grammar and evaluation stay aligned because each node implements one small rule, making a bounded language easy to inspect and test compositionally.
- **Benefit:** immutable trees can be cached and shared while request-specific values remain isolated in contexts.
- **Cost:** every rule adds representation and parsing work, and recursive tree walking is usually slower and less capable than established parser or rules-engine tooling.
- **Boundary condition:** the language must stay deliberately small and validated. Unbounded depth, host-code evaluation, implicit type coercion, or mutable shared nodes turn a simple interpreter into a security and maintenance liability.

## Basic Recap

Parsing builds structure; interpretation gives that structure meaning in a supplied context. Leaves produce values, composite nodes combine them, and the client avoids embedding grammar branches throughout its workflow. The approach pays off only while the grammar and tooling needs remain constrained. Visitor can add operations to an existing tree, while a parser generator or rules engine is often the better choice once the language itself becomes the product.

## Complex Scenario

A fraud review service accepts a restricted rule such as `amount > limit and country in allowedCountries`. A parser produces an abstract syntax tree, and a validator approves fields, types, depth, and node count before the tree enters a bounded cache. Evaluation uses one immutable transaction context and three-valued logic so a missing provider value becomes `UNKNOWN`, not a convenient zero or false. Analysts can revise a rule without deploying host code, but the grammar exposes no arbitrary method calls or I/O.

**Scenario handoff:** the settings client becomes `RuleEngine`, the arithmetic parser becomes the fraud-rule `Parser` and `Validator`, and `AddExpression` becomes `AndExpression`. Numbers and variables become comparisons and membership expressions, while `Context` becomes `EvaluationContext` containing transaction and provider values. The new constraint is decision safety: malformed rules must be rejected before evaluation, and unavailable facts must remain explicit through policy mapping.

### Worked evaluation and invalid-input trace

For rule `r-7`, start with `amount=150`, `limit=100`, `country=US`, and `allowedCountries=[US,CA]`. The tree has depth 2 and three nodes. The alternatives remove `country` from the context and submit the malformed text `amount > and country`.

**How to read this diagram:** the first trace follows parsing, validation, recursive evaluation, and the final decision. The later alternatives show missing data producing `UNKNOWN` and invalid syntax stopping before any expression is evaluated.

```mermaid
sequenceDiagram
  autonumber
  participant Analyst
  participant Engine as RuleEngine
  participant Cache as RuleCache
  participant Parser
  participant Validator
  participant Conjunction as AndExpression
  participant Compare as GreaterThan
  participant Membership as InList
  participant Context as EvaluationContext

  Analyst->>Engine: decide(r-7, amount=150, country=US)
  Engine->>Cache: approvedTree(r-7, ruleText, limits)
  Cache->>Parser: parse(ruleText)
  Parser-->>Cache: And(GreaterThan, InList)
  Cache->>Validator: check(depth=2, nodes=3, fields, types)
  Validator-->>Cache: approved tree
  Cache-->>Engine: immutable expression tree
  Engine->>Conjunction: evaluate(context)
  Conjunction->>Compare: evaluate(context)
  Compare->>Context: read(amount, limit)
  Context-->>Compare: 150, 100
  Compare-->>Conjunction: TRUE
  Conjunction->>Membership: evaluate(context)
  Membership->>Context: read(country, allowedCountries)
  Context-->>Membership: US, [US, CA]
  Membership-->>Conjunction: TRUE
  Conjunction-->>Engine: TRUE
  Engine-->>Analyst: allow(r-7)

  alt Country missing
    Engine->>Conjunction: evaluate(amount=150, limit=100)
    Conjunction-->>Engine: UNKNOWN from InList
    Engine-->>Analyst: apply explicit unknown policy
  else Invalid rule text amount greater-than and country
    Engine->>Cache: approvedTree(r-8, malformedText, limits)
    Cache->>Parser: parse(malformedText)
    Parser--xCache: InvalidRule(expected comparison value)
    Cache-->>Engine: validation failed with no cached tree
    Engine-->>Analyst: reject invalid rule without evaluation
  end
```

### Walkthrough and observable outcome

1. `RuleEngine` requests an approved tree for `r-7`; parsing constructs the `AndExpression`, and validation accepts its depth, node count, fields, and types.
2. `GreaterThan` reads `150` and `100`, returning `TRUE`. `InList` then finds `US` in `[US,CA]`, also returning `TRUE`.
3. Three-valued `AND(TRUE,TRUE)` yields `TRUE`, so the analyst observes `allow(r-7)`. The same immutable tree can be evaluated with another context without changing either result's inputs.
4. Without `country`, the comparison is true but membership is `UNKNOWN`; their conjunction is `UNKNOWN`. Policy must explicitly map that result to review, allow, or deny rather than silently treating it as false.
5. For `amount > and country`, the parser reports the missing comparison value. No tree is cached and no evaluation or fraud decision is claimed; the caller observes `InvalidRule` with a useful location or reason.

### Edge cases

- **Concurrency:** cached expression trees must be immutable, while transaction values, clocks, and provider results belong to per-request contexts.
- **Resource limits:** deep or wide trees can exhaust stack or memory, so enforce depth, node-count, input-length, and cache-size limits before recursive evaluation.
- **Missing or mistyped data:** absent provider values yield `UNKNOWN`; incompatible types should produce a validation error rather than coercion that changes rule meaning.
- **Short-circuiting:** `FALSE AND UNKNOWN` can return `FALSE` without evaluating the right side, but side-effect-free expressions are required for that optimization to remain semantically safe.
- **Cache identity:** a cache key must include rule version or content, not only a reusable analyst label, or an edited rule may evaluate an old tree.

**Sketch** (illustrative pseudocode, not runnable):

```text
RuleEngine.decide(ruleId, ruleText, transaction, providerValues):
    tree = RuleCache.getOrParse(ruleId, ruleText, Parser, resourceLimits)
    Validator.assertApproved(tree, allowedFields, types, depthLimit, nodeLimit)
    context = EvaluationContext(transaction, providerValues)
    value = tree.evaluate(context)
    return policy.decisionFor(value)  # TRUE, FALSE, or UNKNOWN

AndExpression.evaluate(context):
    left = leftExpression.evaluate(context)
    if left == FALSE:
        return FALSE
    right = rightExpression.evaluate(context)
    return threeValuedAnd(left, right)

Parser.parse(text):
    tokens = tokenize(text)
    if tokens do not match grammar:
        raise InvalidRule(withPosition)
    return assembleExpressionTree(tokens)
```

## When to Use / When Not to Use

Use when:
- A small, stable grammar benefits from composable evaluation, such as demo arithmetic, restricted filters, or a deliberately constrained rules language.
- Expression nodes can remain pure and immutable, with syntax, types, resources, and missing-data semantics validated explicitly.
- The team can test parser and evaluator behavior together and does not need a full language toolchain.

Avoid when:
- A table of conditions or direct predicates expresses the rules more clearly without introducing a language.
- The grammar is large, evolving rapidly, performance-critical, or needs debugging and editor tooling; use an established parser, sandbox, or rules engine.
- The proposed implementation evaluates raw host-language strings. That is arbitrary code execution, not a safe Interpreter boundary.

## Examples

Links to runnable code (same fraud-rule scenario, four languages):

- `examples/elixir/interpreter/`
- `examples/dart/interpreter/`
- `examples/go/interpreter/`
- `examples/rust/interpreter/`

Expected outcome: each program evaluates a valid rule to true or allow, handles a missing fact as unknown or an explicit deny-unknown policy, and reports cached-tree reuse, isolated contexts, and resource limits. Dart and Rust actually reject oversized expressions; Elixir and Go report the depth or node-limit checkpoints. Dart also demonstrates false short-circuiting. Output wording and line counts vary, so these checkpoints replace the former shared five-line claim.

Rendered output and source: [Example Gallery](../../examples/gallery.md#interpreter).

## Anti-pattern / Failure Mode

- **Misuse:** a homemade full programming language grows where a decision table or established rules engine would suffice.
- **Review signal:** every grammar extension forces broad changes and still lacks systematic parser, validation, and evaluation tests.

Additional danger comes from expression nodes performing I/O, shared nodes storing request values, or recursive evaluation without resource guards. Those choices break cache isolation, determinism, and availability. Raw `eval` is a critical security failure rather than an extension mechanism. Review malformed-token and type-error tests, three-valued truth tables, cache invalidation by rule content, and maximum-depth inputs. If the language needs exceptions, functions, modules, or debugging tools, stop growing expression classes and select maintained language infrastructure with an explicit sandbox.

## Related

- [Visitor](visitor.md) — Interpreter puts evaluation on expression nodes; Visitor adds an operation over a stable tree without modifying every node.
- [Composite](../structural/composite.md) — nonterminal and terminal expressions form a tree with uniform child treatment.
- [KISS](../../principles/general-design.md#7-kiss-keep-it-simple-stupid) — constrains the grammar to the smallest useful language before tooling cost overtakes the benefit.

## Exercise

1. Extend one runnable rule with `OR`, then evaluate `amount > 100 OR country = US` for contexts that produce true, false, and unknown. Include a truth-table assertion for `FALSE OR UNKNOWN` and verify that cached trees do not retain context values.
2. Submit `amount > and country` and an expression exceeding the node limit. Verify distinct invalid-syntax and resource-limit outcomes with no evaluation side effects. For the introductory arithmetic language, add subtraction and multiplication, document precedence, and check that `3 + x * 2` with `x=4` evaluates to `11` rather than `14`.

## Self-check

- Why should variable values live outside a cached expression tree? <details><summary>Answer</summary>The tree describes the rule, while values belong to one evaluation. Storing them in shared nodes would mix requests, break determinism, and make cache reuse unsafe.</details>
- Why must missing data not automatically become false? <details><summary>Answer</summary>False asserts that a known condition failed, while unknown means the decision lacks a fact. Collapsing them can silently apply the wrong fraud or authorization policy.</details>
- When is Visitor preferable to adding evaluation to every expression? <details><summary>Answer</summary>When the tree types are stable but several independent operations—such as formatting, analysis, and evaluation—should be added without editing every node class.</details>
