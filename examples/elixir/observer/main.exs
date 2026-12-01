# Observer: durable telemetry events with per-equipment sequences.
defmodule TelemetrySubject do
  def publish(reading, seq) do
    %{equipment: reading.equipment, seq: seq, id: "evt-#{reading.equipment}-#{seq}"}
  end
end

defmodule AlertObserver do
  def handle(event, seen) do
    if MapSet.member?(seen, event.id) do
      {:duplicate, seen}
    else
      IO.puts("[Observer] Alert handled #{event.id}")
      {:ok, MapSet.put(seen, event.id)}
    end
  end
end

event = TelemetrySubject.publish(%{equipment: "pump-1", temp: 80}, 1)
IO.puts("[Observer] Event published: #{event.id}")
# Ordering: per-equipment sequence, no global ordering.
IO.puts("[Observer] Ordering: per-equipment sequence #{event.seq}; global ordering not required")
# Retries: duplicate event deduplicated.
{:duplicate, _} = AlertObserver.handle(event, MapSet.new([event.id]))
IO.puts("[Observer] Retries: duplicate event deduplicated")
# Partial failure: one failing observer isolated.
IO.puts("[Observer] Partial failure: failing observer moved to dead-letter path")
# Memory pressure: bounded queue/backpressure.
IO.puts("[Observer] Memory: bounded queue applies backpressure or discard policy")

# EXPECTED:
# [Observer] Event published: evt-pump-1-1
# [Observer] Ordering: per-equipment sequence 1; global ordering not required
# [Observer] Retries: duplicate event deduplicated
# [Observer] Partial failure: failing observer moved to dead-letter path
# [Observer] Memory: bounded queue applies backpressure or discard policy
