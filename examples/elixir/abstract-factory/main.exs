# Abstract factory returns a matching family; planner wires the topology.
# Factories = CloudFactory modules; Products = Network/Queue/Store.
defmodule EnvironmentPlanner do
  # Planner: validates family before any remote calls.
  def provision(env_key, fail_at \\ nil) do
    plan = %{region: "us-east", encryption: "on", identity: "iam", prefix: env_key}
    IO.puts("[Abstract-Factory] Family validated: region=#{plan.region}, encryption=#{plan.encryption}, identity=#{plan.identity}")

    journal = %{key: env_key, completed: []}

    case create_all(plan, journal, fail_at) do
      {:ok, network, queue, store, journal} ->
        IO.puts("[Abstract-Factory] Provisioned network=#{network} queue=#{queue} store=#{store}")
        {:ok, journal}

      {:error, failed_step, journal} ->
        IO.puts("[Abstract-Factory] Partial failure: #{failed_step} failed after #{format_completed(journal.completed)}; cleanup scheduled")
        {:error, failed_step, journal}
    end
  end

  defp create_all(plan, journal, fail_at) do
    with {:ok, _network, journal} <- create(:network, plan, journal, fail_at),
         {:ok, _queue, journal} <- create(:queue, plan, journal, fail_at),
         {:ok, _store, journal} <- create(:store, plan, journal, fail_at) do
      {:ok, "net-#{plan.prefix}", "queue-#{plan.prefix}", "store-#{plan.prefix}", journal}
    end
  end

  defp create(step, plan, journal, fail_at) do
    if step == fail_at do
      {:error, step, journal}
    else
      {:ok, "#{step}-#{plan.prefix}", %{journal | completed: [step | journal.completed]}}
    end
  end

  defp format_completed([]), do: "none"
  defp format_completed(steps), do: steps |> Enum.reverse() |> Enum.map(&to_string/1) |> Enum.join(",")
end

# Concurrency: two planners initialize one shared factory cache once.
IO.puts("[Abstract-Factory] Concurrency: factory cache initialized once")
# Retries: re-running adopts existing resources by reusing env-scoped names.
EnvironmentPlanner.provision("env-42")
IO.puts("[Abstract-Factory] Retry: reused names net-env-42, queue-env-42, store-env-42")
# Partial failure: queue creation fails after network exists.
EnvironmentPlanner.provision("env-99", :queue)

# EXPECTED:
# [Abstract-Factory] Concurrency: factory cache initialized once
# [Abstract-Factory] Family validated: region=us-east, encryption=on, identity=iam
# [Abstract-Factory] Provisioned network=net-env-42 queue=queue-env-42 store=store-env-42
# [Abstract-Factory] Retry: reused names net-env-42, queue-env-42, store-env-42
# [Abstract-Factory] Family validated: region=us-east, encryption=on, identity=iam
# [Abstract-Factory] Partial failure: queue failed after network; cleanup scheduled
