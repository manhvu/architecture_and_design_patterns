# Invoker = Remote. Command = on/off closures with undo. Receiver = Light.
defmodule Light do
  def on, do: "Light is ON"
  def off, do: "light is OFF"
end

defmodule Remote do
  # Invoker: runs a command, then runs its paired undo.
  def press(run, undo) do
    IO.puts("[Command] " <> run.())
    IO.puts("[Command] Undo: " <> undo.())
  end
end

Remote.press(&Light.on/0, &Light.off/0)
