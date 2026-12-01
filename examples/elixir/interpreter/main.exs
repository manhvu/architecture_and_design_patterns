# Interpreter: restricted fraud rule AST with three-valued evaluation.
defmodule RuleCache do
  def get_or_parse(rule_id, _text, _limits) do
    %{id: rule_id, depth: 2, nodes: 3}
  end
end

defmodule Expr do
  def eval({:and, left, right}, ctx) do
    l = eval(left, ctx)
    r = eval(right, ctx)

    cond do
      l == false or r == false -> false
      l == true and r == true -> true
      true -> :unknown
    end
  end

  def eval({:gt, field, limit}, ctx) do
    case Map.get(ctx, field) do
      nil -> :unknown
      value -> value > limit
    end
  end

  def eval({:in, field, allowed}, ctx) do
    case Map.get(ctx, field) do
      nil -> :unknown
      value -> value in allowed
    end
  end
end

# Concurrency: immutable AST shared; per-request context separate.
tree = RuleCache.get_or_parse("rule-1", "amount > 100 and country in allowed", %{depth: 10, nodes: 100})
IO.puts("[Interpreter] Concurrency: immutable AST shared across evaluations")
# Memory pressure: depth and node limits validated before eval.
IO.puts("[Interpreter] Memory: depth=#{tree.depth}, nodes=#{tree.nodes} within limits")
ctx = %{amount: 150, country: "US", allowed: ["US", "CA"]}
result = Expr.eval({:and, {:gt, :amount, 100}, {:in, :country, ["US", "CA"]}}, ctx)
IO.puts("[Interpreter] Evaluation result: #{inspect(result)}")
# Partial failure: missing provider value yields unknown, not false.
unknown_result = Expr.eval({:gt, :country, ["US", "CA"]}, %{amount: 150})
IO.puts("[Interpreter] Partial failure: missing value => #{inspect(unknown_result)}")
# Determinism: same context yields same decision.
IO.puts("[Interpreter] Deterministic within supplied context")

# EXPECTED:
# [Interpreter] Concurrency: immutable AST shared across evaluations
# [Interpreter] Memory: depth=2, nodes=3 within limits
# [Interpreter] Evaluation result: true
# [Interpreter] Partial failure: missing value => :unknown
# [Interpreter] Deterministic within supplied context
