# Component = Entry contract (files and folders share size/1).
# Leaf = file map (own size). Composite = folder map (sums children).
defmodule Entry do
  # Leaf: a single file item reporting its own size.
  def size(%{kind: :file, kb: kb}), do: kb

  # Composite: a folder holding children, totaled recursively.
  def size(%{kind: :folder, children: children}) do
    children |> Enum.map(&size/1) |> Enum.sum()
  end
end

# Client builds the tree: root holds file-a plus docs/file-b.
docs = %{
  kind: :folder,
  name: "docs",
  children: [%{kind: :file, name: "file-b", kb: 250}]
}

root = %{
  kind: :folder,
  name: "root",
  children: [%{kind: :file, name: "file-a", kb: 100}, docs]
}

# Client treats the whole tree through the one size step.
IO.puts("[Composite] root contains file-a (100 KB) and docs/file-b (250 KB)")
IO.puts("[Composite] Total size: #{Entry.size(root)} KB")
