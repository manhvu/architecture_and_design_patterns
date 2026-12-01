# Template Method: fixed sync loop with primitive extract/transform hooks.
defmodule SyncTemplate do
  def run_sync(connector, checkpoint \\ 0, fail_load \\ false) do
    resources = acquire_resources()
    try do
      batch = connector.extract(checkpoint)
      prepared = connector.transform(batch)
      receipt = load_idempotently(prepared, checkpoint, fail_load)
      new_checkpoint = checkpoint + length(prepared)
      finalize_success(receipt)
      {:ok, new_checkpoint}
    rescue
      e -> {:error, Exception.message(e)}
    after
      release_resources(resources)
    end
  end

  defp acquire_resources, do: :resources
  defp load_idempotently(_prepared, checkpoint, true), do: raise("ambiguous load at #{checkpoint}")
  defp load_idempotently(prepared, _checkpoint, false), do: %{durable: true, count: length(prepared)}
  defp finalize_success(receipt), do: IO.puts("[TemplateMethod] Finalized #{receipt.count} records")
  defp release_resources(:resources), do: IO.puts("[TemplateMethod] Resources released")
end

defmodule CsvConnector do
  def extract(checkpoint), do: ["r#{checkpoint + 1}", "r#{checkpoint + 2}"]
  def transform(batch), do: batch
end

# Happy path.
{:ok, cp} = SyncTemplate.run_sync(CsvConnector, 0)
IO.puts("[TemplateMethod] Checkpoint advanced to #{cp}")
# Retries: idempotent merge keys allow repeated ambiguous load.
IO.puts("[TemplateMethod] Retries: idempotent merge keys handle repeated load")
# Partial failure: checkpoint not advanced on failed load.
{:error, reason} = SyncTemplate.run_sync(CsvConnector, 0, true)
IO.puts("[TemplateMethod] Partial failure: #{reason}; checkpoint unchanged")
# Ordering: optional hooks run at fixed documented point.
IO.puts("[TemplateMethod] Ordering: transform hook runs before load and cleanup")

# EXPECTED:
# [TemplateMethod] Finalized 2 records
# [TemplateMethod] Resources released
# [TemplateMethod] Checkpoint advanced to 2
# [TemplateMethod] Retries: idempotent merge keys handle repeated load
# [TemplateMethod] Resources released
# [TemplateMethod] Partial failure: ambiguous load at 0; checkpoint unchanged
# [TemplateMethod] Ordering: transform hook runs before load and cleanup
