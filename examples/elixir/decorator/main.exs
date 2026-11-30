# Component = Coffee contract (describe/cost). ConcreteComponent = black_coffee.
# Decorators = milk/sugar wrap an inner coffee and extend it.
defmodule Coffee do
  # ConcreteComponent: the plain base drink.
  def black_coffee, do: {"Black coffee", 2}

  # Decorator: Milk wraps any coffee, extending description and cost.
  def milk({desc, cost}), do: {"#{desc}, milk", cost + 1}

  # Decorator: Sugar wraps any coffee, extending description and cost.
  def sugar({desc, cost}), do: {"#{desc}, sugar", cost}

  def show({desc, cost}), do: "[Decorator] #{desc}: $#{cost}"
end

# Client stacks decorators around the base at runtime.
plain = Coffee.black_coffee()
loaded = plain |> Coffee.milk() |> Coffee.sugar()

IO.puts(Coffee.show(plain))
IO.puts(Coffee.show(loaded))
