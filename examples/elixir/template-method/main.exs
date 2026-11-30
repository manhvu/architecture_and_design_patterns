# Abstract base = Report template (fixed step order). Primitive step = format/1.
# Concrete exports = CsvReport, PdfReport (vary only the format step).
defmodule Report do
  # Template method: fetch -> format -> save; subclasses fill format/1.
  def export(formatter) do
    IO.puts("[TemplateMethod] #{formatter} export: fetch -> format #{formatter} -> save")
  end
end

Report.export("CSV")
Report.export("PDF")
