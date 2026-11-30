# Subject = Order (holds subscribers, broadcasts). Observers = Email, SMS.
defmodule Email do
  def notify(status), do: IO.puts("[Observer] Email notified: #{status}")
end

defmodule Sms do
  def notify(status), do: IO.puts("[Observer] SMS notified: #{status}")
end

defmodule Order do
  # Subject: broadcasts one status to every registered observer.
  def broadcast(status, observers) do
    full = "Order #42 #{status}"
    IO.puts("[Observer] #{full}")
    Enum.each(observers, fn o -> o.(full) end)
  end
end

Order.broadcast("shipped", [&Email.notify/1, &Sms.notify/1])
