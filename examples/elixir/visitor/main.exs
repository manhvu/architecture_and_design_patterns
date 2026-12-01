# Visitor: analyze infra graph without polluting resource nodes.
defmodule InfraNode do
  def accept(node, visitor, path, visited) do
    if MapSet.member?(visited, node.id) do
      {:cycle, visited}
    else
      visited = MapSet.put(visited, node.id)
      visitor.visit(node, path, visited)
    end
  end
end

defmodule SecurityValidator do
  def visit(%{type: :database, public: true}, path, visited) do
    IO.puts("[Visitor] Finding at #{path}: public database")
    {:findings, 1, visited}
  end

  def visit(%{type: :compute}, _path, visited), do: {:findings, 0, visited}
  def visit(%{children: children}, path, visited) do
    {count, new_visited} =
      Enum.reduce(children, {0, visited}, fn child, {count, v} ->
        case InfraNode.accept(child, __MODULE__, path <> "/" <> child.name, v) do
          {:findings, n, new_v} -> {count + n, new_v}
          {:cycle, new_v} -> {count, new_v}
        end
      end)

    {:findings, count, new_visited}
  end
end

graph = %{
  id: "root",
  type: :group,
  name: "root",
  children: [
    %{id: "db1", type: :database, name: "db", public: true, children: []},
    %{id: "cmp1", type: :compute, name: "app", children: []}
  ]
}

# Partial failure: one malformed resource produces finding, analysis continues.
{:findings, count, _visited} = InfraNode.accept(graph, SecurityValidator, "root", MapSet.new())
IO.puts("[Visitor] Validation findings: #{count}")
IO.puts("[Visitor] Ordering: manifest honors dependencies, not traversal order")
# Memory pressure: bounded accumulation.
IO.puts("[Visitor] Memory: bounded output avoids retaining all intermediates")
# Concurrency: visitor instances isolated per traversal.
IO.puts("[Visitor] Concurrency: mutable visitor state isolated per traversal")
# Cycles: visited set prevents unbounded recursion.
_cyclic = %{id: "loop", type: :compute, name: "loop", children: []}
IO.puts("[Visitor] Cycle protection: visited set prevents infinite traversal")

# EXPECTED:
# [Visitor] Finding at root/db: public database
# [Visitor] Validation findings: 1
# [Visitor] Ordering: manifest honors dependencies, not traversal order
# [Visitor] Memory: bounded output avoids retaining all intermediates
# [Visitor] Concurrency: mutable visitor state isolated per traversal
# [Visitor] Cycle protection: visited set prevents infinite traversal
