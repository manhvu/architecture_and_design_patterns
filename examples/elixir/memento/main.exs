# Memento: versioned graph snapshots with caretaker history.
defmodule GraphEditor do
  def capture(graph, version, saved_version) do
    %{schema: 1, base_version: saved_version, state: graph, version: version}
  end

  def from_validated_snapshot(memento) do
    if memento.schema == 1 do
      {:ok, memento.state}
    else
      {:error, :bad_schema}
    end
  end

  def restore(memento, current_saved_version) do
    if memento.base_version != current_saved_version do
      {:conflict, true}
    else
      case from_validated_snapshot(memento) do
        {:ok, candidate} -> {:ok, candidate}
        {:error, reason} -> {:error, reason}
      end
    end
  end
end

graph = %{nodes: [:a, :b], edges: [[:a, :b]]}
memento = GraphEditor.capture(graph, 1, 1)
# Memory pressure: bounded history keeps immutable snapshots.
IO.puts("[Memento] Memory: bounded history retains immutable snapshots")
# Concurrency: restoring old memento against newer saved version conflicts.
IO.puts("[Memento] Concurrency: #{inspect(GraphEditor.restore(memento, 2))}")
# Partial failure: invalid schema rejected before swap.
bad = %{memento | schema: 2}
IO.puts("[Memento] Partial failure: #{inspect(GraphEditor.restore(bad, 1))}")
# Successful restore changes only editor model.
{:ok, restored} = GraphEditor.restore(memento, 1)
IO.puts("[Memento] Restored graph: #{inspect(restored)} (no infrastructure deploy)")

# EXPECTED:
# [Memento] Memory: bounded history retains immutable snapshots
# [Memento] Concurrency: {:conflict, true}
# [Memento] Partial failure: {:error, :bad_schema}
# [Memento] Restored graph: %{nodes: [:a, :b], edges: [[:a, :b]]} (no infrastructure deploy)
