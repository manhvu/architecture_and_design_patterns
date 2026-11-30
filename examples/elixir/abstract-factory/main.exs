# Abstract factory returns matching family; client uses abstract roles.
defmodule LightButton do
  def render, do: "[Abstract-Factory] Light: button rendered"
end
defmodule LightCheckbox do
  def render, do: "[Abstract-Factory] Light: checkbox rendered"
end
defmodule DarkButton do
  def render, do: "[Abstract-Factory] Dark: button rendered"
end
defmodule DarkCheckbox do
  def render, do: "[Abstract-Factory] Dark: checkbox rendered"
end
defmodule LightFactory do
  def button, do: LightButton
  def checkbox, do: LightCheckbox
end
defmodule DarkFactory do
  def button, do: DarkButton
  def checkbox, do: DarkCheckbox
end
LightFactory.button().render() |> IO.puts()
LightFactory.checkbox().render() |> IO.puts()
DarkFactory.button().render() |> IO.puts()
DarkFactory.checkbox().render() |> IO.puts()
