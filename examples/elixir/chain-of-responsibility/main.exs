# Handler chain: Level1 -> Level2 -> Manager. Each link handles or forwards.
# Client = ticket sender. Handlers = Level1, Level2, Manager.
defmodule Level2 do
  def handle(severity) do
    IO.puts("[ChainOfResponsibility] Level2 handled ticket (severity #{severity})")
  end
end

defmodule Level1 do
  # Head of chain: only severity 1 stays here, rest forward.
  def handle(1), do: IO.puts("[ChainOfResponsibility] Level1 handled ticket (severity 1)")
  def handle(severity) do
    IO.puts("[ChainOfResponsibility] Level1 passing ticket (severity #{severity})")
    Level2.handle(severity)
  end
end

Level1.handle(2)
