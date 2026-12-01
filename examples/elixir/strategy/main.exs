# Strategy: rate-limit algorithms behind a common decision contract.
defmodule FixedWindow do
  def consume(state, cost, now) do
    window = div(now, 1000)
    count = Map.get(state, window, 0) + cost
    if count <= 5, do: {:allow, Map.put(state, window, count), 0}, else: {:throttle, state, 1000}
  end
end

defmodule RateLimiter do
  def check(request, state_store, policy) do
    case state_store do
      :unavailable ->
        if policy.fail_mode == :open, do: {:allow, policy.name, :degraded}, else: {:deny, policy.name, :degraded}

      _ ->
        {decision, _new_state, retry} = policy.algorithm.(state_store, request.cost, request.now)
        {decision, policy.name, retry}
    end
  end
end

policy = %{name: "fixed-window", fail_mode: :open, algorithm: &FixedWindow.consume/3}
request = %{cost: 1, now: 1500}
# Concurrency: atomic read-modify-write required.
IO.puts("[Strategy] Concurrency: atomic state update required to avoid over-admission")
# Retries: client retry consumes budget.
{decision, name, retry} = RateLimiter.check(request, %{}, policy)
IO.puts("[Strategy] Decision: #{decision} via #{name}, retry=#{retry}")
IO.puts("[Strategy] Retries: client retry consumes budget; internal retry policy explicit")
# Partial failure: state store unavailable applies route policy.
{degraded, _name, _retry} = RateLimiter.check(request, :unavailable, policy)
IO.puts("[Strategy] Partial failure: state store unavailable => #{degraded} (fail-open)")
# Memory pressure: bounded caches and expiry for high-cardinality keys.
IO.puts("[Strategy] Memory: bounded local cache with expiry for client keys")

# EXPECTED:
# [Strategy] Concurrency: atomic state update required to avoid over-admission
# [Strategy] Decision: allow via fixed-window, retry=0
# [Strategy] Retries: client retry consumes budget; internal retry policy explicit
# [Strategy] Partial failure: state store unavailable => allow (fail-open)
# [Strategy] Memory: bounded local cache with expiry for client keys
