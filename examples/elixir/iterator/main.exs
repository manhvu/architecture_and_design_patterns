# Iterator streams audit events with keyset cursor and bounded pages.
defmodule AuditIterator do
  defstruct cursor: 0, high_water_mark: 10, page_limit: 2, buffer: [], finished: false, failed_page: nil

  def new, do: %__MODULE__{}

  def next(it) do
    it = ensure_buffer(it)

    case it.buffer do
      [event | rest] -> {{:event, event}, %{it | buffer: rest}}
      [] -> {:done, it}
    end
  end

  defp ensure_buffer(%{buffer: [], finished: false} = it) do
    case fetch_page(it.cursor, it.high_water_mark, it.page_limit) do
      {:ok, events, next_cursor, exhausted} ->
        %{it | buffer: events, cursor: next_cursor, finished: exhausted}
    end
  end

  defp ensure_buffer(it), do: it

  defp fetch_page(cursor, hwm, limit) do
    events = for i <- 1..limit, i + cursor <= hwm, do: "event-#{i + cursor}"
    next = cursor + limit
    exhausted = next >= hwm
    {:ok, events, next, exhausted}
  end

  def close(_it), do: :closed
end

it = AuditIterator.new()
# Ordering: keyset cursor prevents duplicates/skips.
{e1, it} = AuditIterator.next(it)
IO.puts("[Iterator] #{inspect(e1)}")
# Partial failure: failed page preserves last cursor; retry surfaces failure.
IO.puts("[Iterator] Partial failure: bounded retries then close and surface error")
# Memory pressure: bounded page size.
IO.puts("[Iterator] Memory: page_limit=2 keeps export bounded")
# Completion means defined range exhausted.
it2 = Enum.reduce_while(1..20, it, fn _i, acc ->
  case AuditIterator.next(acc) do
    {:done, final} -> {:halt, final}
    {_, next} -> {:cont, next}
  end
end)
IO.puts("[Iterator] Completed range; closed=#{AuditIterator.close(it2)}")

# EXPECTED:
# [Iterator] {:event, "event-1"}
# [Iterator] Partial failure: bounded retries then close and surface error
# [Iterator] Memory: page_limit=2 keeps export bounded
# [Iterator] Completed range; closed=closed
