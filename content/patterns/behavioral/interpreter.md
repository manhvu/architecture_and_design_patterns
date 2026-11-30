# Interpreter

## Intent

Define a tiny language as composable expression objects, each able to evaluate itself in a shared context.

## Motivation

A settings page lets power users type rules like "3 + x" where x is a live value. A tangle of string splits and special cases breaks the moment subtraction or nesting appears. Modeling each piece — numbers, variables, plus — as an expression that evaluates itself turns parsing into assembly and evaluation into one recursive call.

## Structure

```mermaid
flowchart LR
  Client[Client] --> Expr[Expression]
  Expr --> Num[Number]
  Expr --> Var[Variable]
  Expr --> Add[Add]
  Add --> Expr
  Client --> Ctx[Context x=4]
```

- Context — holds variable bindings (here x = 4) every expression can read.
- Abstract Expression — the shared evaluate contract.
- Terminal expressions (Number, Variable) — leaves with no children.
- Nonterminal expression (Add) — combines child expressions and evaluates them.

## Consequences

- Benefit: each grammar rule is one small unit; extending the language means adding a unit, not rewriting a parser.
- Cost: class count grows per rule, and interpretation is slower than compiled code — unsuitable for large or hot languages.

## When to Use / When Not to Use

Use when:
- The language is tiny and stable (config rules, simple filters, demo arithmetic).
- You want evaluation logic next to each rule for readability.

Avoid when:
- The grammar is large, performance matters, or a real parser library already exists — use a parser instead.

## Examples

- `examples/elixir/interpreter/`
- `examples/dart/interpreter/`
- `examples/go/interpreter/`
- `examples/rust/interpreter/`

Expected outcome: evaluating "3 + x" with x = 4 prints 7.

## Anti-pattern / Failure Mode

- Misuse: A full language where a data table or existing parser would do.
- Review signal: Grammar changes forcing edits across every expression class.
- See [depth](depth/interpreter.md) for edge cases and failure walkthrough.

## Related

- [Visitor](visitor.md) — evaluate a tiny language vs add operations over a structure.
- [Composite](../structural/composite.md) — expression trees are composites.
- [KISS](../../principles/general-design.md#7-kiss-keep-it-simple-stupid) — prefer the smallest language that works.

## Exercise

Add a Subtract expression and evaluate "10 - x" with x = 4. Then add Multiply and check "3 + x * 2" — decide whether your parser handles precedence or evaluates left to right, and document it.

## Self-check

- Where do variables get their values? <details><summary>Answer</summary>From the shared Context object passed into every evaluate call, not from the expression nodes themselves.</details>
- Terminal vs nonterminal: what differs? <details><summary>Answer</summary>Terminal nodes are leaves (a number or variable lookup); nonterminal nodes hold child expressions and combine their results.</details>
- When should you NOT use Interpreter? <details><summary>Answer</summary>For a big or fast language — grammar growth explodes class count and tree-walking is slow; reach for a parser generator.</details>
