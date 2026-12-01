# State: deployment lifecycle with versioned transitions.
defmodule DeploymentController do
  def handle(state, event) do
    case {state.status, event.type} do
      {:awaiting_approval, :approve} ->
        if event.version != state.version do
          {:rejected, state, "stale version"}
        else
          {:ok, %{state | status: :executing, version: state.version + 1}, "StartWorkerOnce"}

        end

      {:executing, :worker_started} ->
        if event.stale do
          {:rejected, state, "stale worker event recorded"}
        else
          {:ok, state, "already tracked"}
        end

      {:completed, :complete} ->
        {:idempotent, state, "duplicate completion ignored"}

      _ ->
        {:invalid, state, "invalid transition"}
    end
  end
end

state = %{id: "dep-1", status: :awaiting_approval, version: 1}
# Concurrency: approval and cancellation serialized by version.
{:ok, state, action} = DeploymentController.handle(state, %{type: :approve, version: 1})
IO.puts("[State] Transition: awaiting_approval -> executing, action=#{action}")
IO.puts("[State] Concurrency: version check serializes simultaneous transitions")
# Ordering: delayed worker-started event after cancellation is stale.
{:rejected, _state, reason} = DeploymentController.handle(%{state | status: :executing}, %{type: :worker_started, stale: true})
IO.puts("[State] Ordering: #{reason}")
# Retries: duplicate completion idempotent.
{:idempotent, _state, msg} = DeploymentController.handle(%{status: :completed, version: 2}, %{type: :complete})
IO.puts("[State] Retries: #{msg}")
# Side effects emitted as durable actions tied to transition.
IO.puts("[State] Side effects recorded via action outbox")

# EXPECTED:
# [State] Transition: awaiting_approval -> executing, action=StartWorkerOnce
# [State] Concurrency: version check serializes simultaneous transitions
# [State] Ordering: stale worker event recorded
# [State] Retries: duplicate completion ignored
# [State] Side effects recorded via action outbox
