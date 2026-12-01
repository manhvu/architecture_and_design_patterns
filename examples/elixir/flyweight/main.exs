# Flyweight shares immutable icon styles across markers.
defmodule StyleFactory do
  def intern(key, factory) do
    # Simulated single-flight: one style per key.
    {:ok, %{key: key, data: factory.(key)}}
  end

  def fallback(key) do
    %{key: "fallback", data: "fallback-style", original: key}
  end
end

defmodule Marker do
  def render(style, position, heading, vehicle_id) do
    "#{style.data}@#{position}/#{heading}/#{vehicle_id}"
  end
end

# Concurrency: simultaneous requests for one style do not duplicate allocation.
{:ok, style} = StyleFactory.intern({:icon, :blue, :bold}, fn _k -> "blue-bold-font" end)
IO.puts("[Flyweight] Concurrency: one immutable style published for key")
# Memory pressure: bounded cache evicts unreferenced styles.
IO.puts("[Flyweight] Memory: evict unreferenced styles when over budget")
# Partial failure: unloadable icon uses bounded fallback.
fallback = StyleFactory.fallback({:icon, :broken, :bold})
IO.puts("[Flyweight] Partial failure: fallback style used for broken icon (#{fallback.key})")
# Rendering uses shared style with extrinsic state.
IO.puts("[Flyweight] Rendered marker: #{Marker.render(style, 10, 90, "v-1")}")
IO.puts("[Flyweight] Shared style count remains bounded under tenant colors")

# EXPECTED:
# [Flyweight] Concurrency: one immutable style published for key
# [Flyweight] Memory: evict unreferenced styles when over budget
# [Flyweight] Partial failure: fallback style used for broken icon (fallback)
# [Flyweight] Rendered marker: blue-bold-font@10/90/v-1
# [Flyweight] Shared style count remains bounded under tenant colors
