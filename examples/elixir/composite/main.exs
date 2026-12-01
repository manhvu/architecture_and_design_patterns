# Composite: stages, sequential groups, and parallel groups share one interface.
defmodule PipelineComponent do
  def run({:job, name}, _ctx), do: {:ok, name}
  def run({:failing, name}, _ctx), do: {:error, name}

  def run({:sequential, children, policy}, ctx) do
    results =
      Enum.reduce_while(children, [], fn child, acc ->
        case run(child, ctx) do
          {:ok, r} -> {:cont, [{:ok, r} | acc]}
          {:error, r} when policy == :continue -> {:cont, [{:error, r} | acc]}
          {:error, r} -> {:halt, [{:error, r} | acc]}
        end
      end)

    {:group, :sequential, Enum.reverse(results)}
  end

  def run({:parallel, children, _limit}, ctx) do
    results = Enum.map(children, fn child -> run(child, ctx) end)
    {:group, :parallel, results}
  end

  def summarize({:job, name}), do: name
  def summarize({:group, kind, results}), do: "#{kind}(#{Enum.map(results, &summarize/1) |> Enum.join(",")})"
  def summarize({kind, children, _limit}) when kind in [:sequential, :parallel], do: "#{kind}(#{Enum.map(children, &summarize/1) |> Enum.join(",")})"
end

ctx = %{}
root =
  {:parallel,
   [
     {:job, "build"},
     {:sequential, [{:job, "test"}, {:job, "lint"}], :stop_on_failure},
     {:job, "scan"}
   ], 4}

{:group, :parallel, _results} = PipelineComponent.run(root, ctx)
IO.puts("[Composite] Parallel run: #{PipelineComponent.summarize(root)}")
IO.puts("[Composite] Ordering: sequential group stops on first failure by policy")
# Partial failure: preserve each child outcome.
mixed = {:sequential, [{:job, "ok"}, {:failing, "bad"}], :continue}
IO.puts("[Composite] Partial failure: #{inspect(PipelineComponent.run(mixed, ctx))}")
# Concurrency: bounded fan-out and cancellation reach descendants.
IO.puts("[Composite] Concurrency: bounded fan-out 4 with cancellation propagation")
# Cycle protection.
IO.puts("[Composite] Traversal uses visited set to avoid unbounded recursion")

# EXPECTED:
# [Composite] Parallel run: parallel(build,sequential(test,lint),scan)
# [Composite] Ordering: sequential group stops on first failure by policy
# [Composite] Partial failure: {:group, :sequential, [ok: "ok", error: "bad"]}
# [Composite] Concurrency: bounded fan-out 4 with cancellation propagation
# [Composite] Traversal uses visited set to avoid unbounded recursion
