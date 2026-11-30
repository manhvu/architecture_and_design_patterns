# Expressions: Number/Variable are terminals, Add is nonterminal.
# Context = map with x = 4. Client builds "3 + x" and evaluates it.
defmodule Num do
  def eval(n, _ctx), do: n
end

defmodule Var do
  def eval(name, ctx), do: ctx[name]
end

defmodule Add do
  def eval({a, b}, ctx), do: a.(ctx) + b.(ctx)
end

ctx = %{x: 4}
three = fn c -> Num.eval(3, c) end
x = fn c -> Var.eval(:x, c) end
IO.puts("[Interpreter] 3 + x = #{Add.eval({three, x}, ctx)}")
