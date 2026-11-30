# Subsystems = Lights, Screen, Sound. Facade = HomeTheater.start_movie/0.
# Client (Viewer) calls the one Facade step instead of three devices.
defmodule Lights do
  # Subsystem: knows only how to dim itself.
  def dim, do: "[Facade] Lights dimmed"
end

defmodule Screen do
  # Subsystem: knows only how to lower itself.
  def lower, do: "[Facade] Screen lowered"
end

defmodule Sound do
  # Subsystem: knows only how to play picture with sound.
  def play, do: "[Facade] Playing movie with picture and sound"
end

defmodule HomeTheater do
  # Facade: owns the dim -> lower -> play order for the common path.
  def start_movie do
    IO.puts(Lights.dim())
    IO.puts(Screen.lower())
    IO.puts(Sound.play())
  end
end

# Client: one call runs the whole movie-night routine.
HomeTheater.start_movie()
