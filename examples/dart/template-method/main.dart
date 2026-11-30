// Abstract base = Report (owns template). Primitive step = format().
// Concrete exports = CsvReport, PdfReport (vary only format).
abstract class Report {
  String format();
  // Template method: fixed step order, one varying step.
  void export() {
    print('[TemplateMethod] ${format()} export: fetch -> format ${format()} -> save');
  }
}

class CsvReport extends Report {
  @override
  String format() => 'CSV';
}

class PdfReport extends Report {
  @override
  String format() => 'PDF';
}

void main() {
  CsvReport().export();
  PdfReport().export();
}
