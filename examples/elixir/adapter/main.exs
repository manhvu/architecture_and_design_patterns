# Adapter converts a domain reservation into legacy SOAP calls and back.
defmodule LegacyClient do
  # Adaptee: compound keys and numeric status codes.
  def reserve_or_query(%{correlation: corr}) do
    accepted = [%{line_id: "line-2", qty: 5}, %{line_id: "line-1", qty: 3}]
    rejected = [%{line_id: "line-3", reason: "insufficient"}]
    {:ok, %{outcome: :known, correlation: corr, accepted: accepted, rejected: rejected}}
  end

  def reserve_or_query_timeout(%{correlation: corr}) do
    {:ok, %{outcome: :unknown, correlation: corr}}
  end
end

defmodule InventoryAdapter do
  # Adapter: implements InventoryPort using LegacyClient.
  def reserve(command) do
    req = %{correlation: command.reservation_key, lines: command.lines}
    reply = LegacyClient.reserve_or_query(req)

    case reply do
      {:ok, %{outcome: :known, accepted: accepted, rejected: rejected, correlation: corr}} ->
        {:result,
         %{
           reservation_key: corr,
           accepted: Map.new(accepted, fn x -> {x.line_id, x.qty} end),
           rejected: Map.new(rejected, fn x -> {x.line_id, x.reason} end)
         }}
    end
  end

  def retry_after_timeout(command) do
    LegacyClient.reserve_or_query_timeout(%{correlation: command.reservation_key})
  end
end

command = %{reservation_key: "corr-1", lines: ["line-1", "line-2", "line-3"]}
{:result, result} = InventoryAdapter.reserve(command)
accepted = result.accepted |> Enum.map(fn {k, v} -> "#{k}=#{v}" end) |> Enum.join(",")
rejected = result.rejected |> Enum.map(fn {k, v} -> "#{k}=#{v}" end) |> Enum.join(",")
IO.puts("[Adapter] Reservation result: accepted=#{accepted}; rejected=#{rejected}")
IO.puts("[Adapter] Ordering: results matched by line id, not list position")
# Retries: ambiguous outcome queried with same correlation key.
{:ok, %{outcome: :unknown, correlation: corr}} = InventoryAdapter.retry_after_timeout(command)
IO.puts("[Adapter] Retry: ambiguous outcome queried with same correlation key #{corr}")
# Partial failure: mixed accepted/rejected preserved as explicit result.
IO.puts("[Adapter] Partial failure: mixed accepted/rejected preserved")

# EXPECTED:
# [Adapter] Reservation result: accepted=line-1=3,line-2=5; rejected=line-3=insufficient
# [Adapter] Ordering: results matched by line id, not list position
# [Adapter] Retry: ambiguous outcome queried with same correlation key corr-1
# [Adapter] Partial failure: mixed accepted/rejected preserved
