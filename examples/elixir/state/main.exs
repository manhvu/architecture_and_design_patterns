# Context = Player (holds current state). States = Stopped/Playing/Paused.
# Each state handles presses and returns the next state.
defmodule Stopped do
  def play, do: {:playing, "[State] Stopped -> Playing"}
end

defmodule Playing do
  def pause, do: {:paused, "[State] Playing -> Paused"}
end

defmodule Paused do
  def play, do: {:playing, "[State] Paused -> Playing"}
end

{_, m1} = Stopped.play()
IO.puts(m1)
{_, m2} = Playing.pause()
IO.puts(m2)
{_, m3} = Paused.play()
IO.puts(m3)
