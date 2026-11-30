# Mediator = ChatRoom routes everything. Colleagues = Alice, Bob.
# Users never reference each other, only the room.
defmodule ChatRoom do
  # Mediator: delivers a message from one colleague to another.
  def send(from, to, text) do
    IO.puts("[Mediator] #{from} -> #{to} via room: #{text}")
  end
end

ChatRoom.send("Alice", "Bob", "Hi Bob!")
ChatRoom.send("Bob", "Alice", "Hi Alice!")
