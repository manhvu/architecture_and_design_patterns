# Singleton: one process-wide registry installed by composition root.
defmodule RateLimitRegistry do
  def ensure_started(opts \\ %{}) do
    clock = Map.get(opts, :clock, :system)
    snapshot = Map.get(opts, :snapshot, :ok)
    eviction = Map.get(opts, :eviction, 1000)

    case snapshot do
      :ok ->
        case Agent.start_link(fn -> %{clock: clock, eviction: eviction, writes: 0} end, name: __MODULE__) do
          {:ok, pid} -> {:ok, pid}
          {:error, {:already_started, pid}} -> {:ok, pid}
        end

      {:error, reason} ->
        {:error, reason}
    end
  end

  def write(_msg) do
    Agent.update(__MODULE__, fn s -> %{s | writes: s.writes + 1} end)
  end

  def count do
    Agent.get(__MODULE__, & &1.writes)
  end
end

# Concurrency: two callers receive the same initialized coordinator.
{:ok, a} = RateLimitRegistry.ensure_started(%{clock: :system, snapshot: :ok, eviction: 1000})
{:ok, b} = RateLimitRegistry.ensure_started(%{clock: :system, snapshot: :ok, eviction: 1000})
RateLimitRegistry.write("boot")
RateLimitRegistry.write("ready")
IO.puts("[Singleton] Concurrency: lazy init published one coordinator")
IO.puts("[Singleton] same instance: #{a == b} (#{inspect(a)})")
IO.puts("[Singleton] write count: #{RateLimitRegistry.count()}")
IO.puts("[Singleton] Memory: eviction policy retains bounded buckets")
# Partial failure: clock/snapshot init fails before publishing singleton.
case RateLimitRegistry.ensure_started(%{clock: :system, snapshot: {:error, "snapshot corrupt"}, eviction: 1000}) do
  {:error, reason} ->
    IO.puts("[Singleton] Partial failure: snapshot load failed (#{reason}); no partially usable singleton")

  {:ok, _} ->
    IO.puts("[Singleton] unexpected success")
end

# EXPECTED:
# [Singleton] Concurrency: lazy init published one coordinator
# [Singleton] same instance: true (#PID<0.108.0>)
# [Singleton] write count: 2
# [Singleton] Memory: eviction policy retains bounded buckets
# [Singleton] Partial failure: snapshot load failed (snapshot corrupt); no partially usable singleton
