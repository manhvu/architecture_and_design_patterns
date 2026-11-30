# Client expects print(doc). Target = Printer behaviour.
# Adapter wraps Adaptee (LegacyPrinter with old_print/1).
defmodule Printer do
  # Target: the contract the client depends on.
  @callback print(doc :: String.t()) :: :ok
end

defmodule LegacyPrinter do
  # Adaptee: old interface the client cannot use directly.
  def old_print(text) do
    "[Adapter] Legacy printer printed: #{text}"
  end
end

defmodule PrinterAdapter do
  # Adapter: implements Target by translating to the Adaptee.
  @behaviour Printer
  @impl true
  def print(doc) do
    IO.puts("[Adapter] Client prints: #{doc}")
    IO.puts(LegacyPrinter.old_print(doc))
    :ok
  end
end

# Client: talks only to the Target contract.
PrinterAdapter.print("Hello, docs!")
