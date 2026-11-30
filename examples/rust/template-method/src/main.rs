// Abstract base = Report trait (owns template). Primitive step = format().
// Concrete exports = CsvReport, PdfReport (vary only format).
trait Report {
    fn format(&self) -> &'static str;
    // Template method: fixed step order, one varying step.
    fn export(&self) {
        let f = self.format();
        println!("[TemplateMethod] {f} export: fetch -> format {f} -> save");
    }
}

struct CsvReport;
impl Report for CsvReport {
    fn format(&self) -> &'static str {
        "CSV"
    }
}

struct PdfReport;
impl Report for PdfReport {
    fn format(&self) -> &'static str {
        "PDF"
    }
}

fn main() {
    CsvReport.export();
    PdfReport.export();
}
