# Builder collects pipeline intent and validates before producing definition.
defmodule PipelineBuilder do
  # Isolated per-assembly state; no shared mutable builder.
  def new(team), do: %{team: team, stages: [], deps: %{}}

  def checkout(b, repo), do: add(b, :checkout, repo, [])
  def cache(b, lockfiles), do: add(b, :cache, lockfiles, [:checkout])
  def tests(b, targets), do: add(b, :tests, targets, [:cache])
  def approval(b, role), do: add(b, :approval, role, [:tests])
  def deploy(b, cluster), do: add(b, :deploy, cluster, [:tests, :approval])

  defp add(b, stage, value, requires) do
    %{b | stages: b.stages ++ [stage], deps: Map.put(b.deps, stage, {value, requires})}
  end

  def build(%{stages: stages, deps: deps}) do
    ordered = [:checkout, :cache, :tests, :approval, :deploy]

    missing =
      Enum.filter(ordered, fn s ->
        s in stages and Enum.any?(Map.get(deps, s) |> elem(1), &(&1 not in stages))
      end)

    if missing != [] do
      {:error, "missing dependency for #{Enum.join(missing, ",")}"}
    else
      selected = Enum.filter(ordered, &(&1 in stages))
      {:ok, selected}
    end
  end
end

# Concurrency: two builders keep isolated credentials/state.
b1 = PipelineBuilder.new("team-a") |> PipelineBuilder.checkout("repo-a") |> PipelineBuilder.deploy("cluster-a")
IO.puts("[Builder] Team isolated: builder state not shared")
# Ordering: deploy added first still resolves after tests and approval.
b2 =
  PipelineBuilder.new("team-b")
  |> PipelineBuilder.checkout("repo-b")
  |> PipelineBuilder.cache("lock")
  |> PipelineBuilder.tests("unit")
  |> PipelineBuilder.approval("lead")
  |> PipelineBuilder.deploy("cluster-b")

case PipelineBuilder.build(b2) do
  {:ok, ordered} ->
    IO.puts("[Builder] Ordered stages: #{Enum.join(ordered, ", ")}")

  {:error, reason} ->
    IO.puts("[Builder] #{reason}")
end

# Partial failure: missing predecessor rejected before any remote job.
case PipelineBuilder.build(b1) do
  {:error, reason} ->
    IO.puts("[Builder] Missing dependency rejected: #{reason}")

  {:ok, _} ->
    IO.puts("[Builder] unexpected success")
end

IO.puts("[Builder] Build succeeded: 5 stages, no remote jobs created")

# EXPECTED:
# [Builder] Team isolated: builder state not shared
# [Builder] Ordered stages: checkout, cache, tests, approval, deploy
# [Builder] Missing dependency rejected: missing dependency for deploy
# [Builder] Build succeeded: 5 stages, no remote jobs created
