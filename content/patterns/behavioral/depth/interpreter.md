# Interpreter — Depth

> Main page: [interpreter](../interpreter.md).

## Basic Recap

Interpreter represents the grammar of a small language as expressions that can
be evaluated in a context. Terminal expressions read values or constants, and
nonterminal expressions combine child expressions according to language rules.
Parsing builds the expression tree; evaluation interprets it without embedding
language-specific branches throughout the client. This suits a bounded grammar,
not the accidental creation of an unmaintainable general-purpose language.

## Complex Scenario

A fraud review service lets analysts write a restricted rules language such as
`amount > limit and country in allowedCountries`. A parser produces an abstract
syntax tree, a validator checks fields and types, and expressions evaluate
against one transaction context. Approved trees are cached so repeated decisions
do not repeatedly parse the same rule text. Analysts can change rules without
deploying the decision service, but they cannot execute arbitrary host code.

**Edge cases**

- **Concurrency:** Immutable expression trees may be shared across evaluations,
  while transaction values and random or clock inputs must remain in a separate
  per-request context.
- **Memory pressure:** Rule caching needs size limits, and deep or very wide
  expressions require depth and node-count validation before recursive
  evaluation exhausts the stack.
- **Partial failure:** A missing risk-provider value should yield an explicit
  unknown or policy-driven outcome instead of being coerced to zero or false.

Evaluation must be deterministic within the supplied context, with a clear
three-valued comparison policy if unknown values are part of rule decisions.

**Sketch** (illustrative pseudocode, not runnable):

```text
AndExpression.evaluate(context):
    left = leftExpression.evaluate(context)
    if left == FALSE:
        return FALSE
    right = rightExpression.evaluate(context)
    return threeValuedAnd(left, right)

RuleEngine.decide(transaction):
    tree = ruleCache.getOrParse(ruleId, ruleText, limits)
    validator.assertApproved(tree)
    context = EvaluationContext(transaction, providerValues)
    return tree.evaluate(context).toDecision(policy)
```

## Anti-Pattern / Failure Modes

- **Misuse symptom:** New operators, statements, variables, and exceptions are
  added until a homemade interpreter becomes an untested programming language.
  Evaluating raw strings as host-language code to escape grammar maintenance is
  a severe security failure, not a convenient extension.
- **Review signal:** Watch for expression classes that perform I/O, mutable
  variables stored in shared tree nodes, recursive evaluation with no depth
  guard, and grammar changes without parser and validation tests. If domain
  rules need full language tooling, use an established sandbox or embed a
  deliberately selected rules engine instead.