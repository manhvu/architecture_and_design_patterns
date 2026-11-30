# Originator = Editor (makes/restores snapshots). Memento = text string.
# Caretaker = history variable below, stored without inspection.
defmodule Editor do
  # Originator: snapshot is just the text; only Editor interprets it.
  def save(text), do: text
  def restore(snapshot), do: snapshot
end

draft = "Hello"
IO.puts("[Memento] Draft: #{draft}")
snapshot = Editor.save(draft)
draft = "Hello World"
IO.puts("[Memento] Draft: #{draft}")
IO.puts("[Memento] Restored: #{Editor.restore(snapshot)}")
