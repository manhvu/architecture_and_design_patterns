# Elements = Circle, Square (each has accept/2). Visitors = Area, Export.
# Client = loop below pairing shapes with visitors.
defmodule Circle do
  def accept(shape, visitor), do: visitor.(shape)
end

defmodule Square do
  def accept(shape, visitor), do: visitor.(shape)
end

area = fn
  {:circle, r} -> IO.puts("[Visitor] Circle area = #{Float.round(3.14 * r * r, 2)}")
  {:square, s} -> IO.puts("[Visitor] Square area = #{s * s}")
end
export_count = fn shapes -> IO.puts("[Visitor] Exported #{length(shapes)} shapes") end

shapes = [{:circle, 2}, {:square, 4}]
Circle.accept(Enum.at(shapes, 0), area)
Square.accept(Enum.at(shapes, 1), area)
export_count.(shapes)
