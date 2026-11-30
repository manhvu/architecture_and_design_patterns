# Singleton: one shared Agent owns the counter.
# Get Instance = AuditLog.start/ensure_started returns same pid.
# The One Instance = named Agent; Shared Resource = counter state.
defmodule AuditLog do
  def ensure_started do
    case Agent.start_link(fn -> %{writes: 0} end, name: __MODULE__) do
      {:ok, pid} -> pid
      {:error, {:already_started, pid}} -> pid
    end
  end

  def write(_msg) do
    Agent.update(__MODULE__, fn s -> %{s | writes: s.writes + 1} end)
  end

  def count do
    Agent.get(__MODULE__, & &1.writes)
  end
end

a = AuditLog.ensure_started()
b = AuditLog.ensure_started()
AuditLog.write("boot")
AuditLog.write("ready")
IO.puts("[Singleton] same instance: #{a == b} (#{inspect(a)})")
IO.puts("[Singleton] write count: #{AuditLog.count()}")
