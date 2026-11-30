// Client expects print_doc. Target = Printer trait.
// Adapter wraps Adaptee (LegacyPrinter with old_print).
struct LegacyPrinter;

// Adaptee: old interface the client cannot use directly.
impl LegacyPrinter {
    fn old_print(&self, text: &str) -> String {
        format!("[Adapter] Legacy printer printed: {text}")
    }
}

// Target: the contract the client depends on.
trait Printer {
    fn print_doc(&self, doc: &str);
}

struct PrinterAdapter {
    // Adapter: implements Target by translating to the Adaptee.
    adaptee: LegacyPrinter,
}

impl Printer for PrinterAdapter {
    fn print_doc(&self, doc: &str) {
        println!("[Adapter] Client prints: {doc}");
        println!("{}", self.adaptee.old_print(doc));
    }
}

fn main() {
    // Client: talks only to the Target contract.
    let printer = PrinterAdapter { adaptee: LegacyPrinter };
    printer.print_doc("Hello, docs!");
}
