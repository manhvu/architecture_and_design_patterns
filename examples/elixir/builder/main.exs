# Director runs steps; Concrete builders produce their product.
defmodule ReportBuilder do
  def build(format, rows) do
    header = "[Builder] Monthly report (#{format})"
    body = "[Builder] Rows: #{Enum.join(rows, ",")}"
    footer = "[Builder] Footer: #{length(rows)} rows, done"
    [header, body, footer]
  end
end
ReportBuilder.build("pdf", ["a", "b", "c"]) |> Enum.each(&IO.puts/1)
