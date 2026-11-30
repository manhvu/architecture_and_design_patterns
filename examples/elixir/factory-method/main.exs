# Creator declares factory step; Concrete creators choose product.
# Products: EmailSender, SmsSender share send/1.
defmodule EmailSender do
  def send(msg), do: "[Factory-Method] Email sent via SMTP: #{msg}"
end
defmodule SmsSender do
  def send(msg), do: "[Factory-Method] SMS sent via carrier: #{msg}"
end
defmodule EmailCreator do
  def sender, do: EmailSender
end
defmodule SmsCreator do
  def sender, do: SmsSender
end
EmailCreator.sender().send("hello") |> IO.puts()
SmsCreator.sender().send("hello") |> IO.puts()
