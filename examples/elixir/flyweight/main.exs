# Flyweight = font style record shared across glyphs.
# Factory = StyleFactory caches one record per style name.
# Context = lightweight glyph map (position + style reference).
defmodule StyleFactory do
  # Factory: hands out the same record for repeat style requests.
  @styles %{"bold" => "bold-font-data", "italic" => "italic-font-data"}

  def style(name), do: Map.fetch!(@styles, name)
  def shared_count, do: map_size(@styles)
end

# Client renders 1000 glyphs through the factory: only 2 shared records.
glyphs =
  for i <- 1..1000 do
    name = if rem(i, 2) == 0, do: "bold", else: "italic"
    # Context: tiny per-item data plus a shared Flyweight reference.
    %{pos: i, style: StyleFactory.style(name)}
  end

total = length(glyphs)
shared = StyleFactory.shared_count()

IO.puts("[Flyweight] Total glyphs: #{total}, shared styles: #{shared}")
IO.puts("[Flyweight] Reused font data #{total - shared} times")
