// Client expects printDoc. Target = Printer.
// Adapter wraps Adaptee (LegacyPrinter with oldPrint).
class LegacyPrinter {
  // Adaptee: old interface the client cannot use directly.
  String oldPrint(String text) => '[Adapter] Legacy printer printed: $text';
}

abstract class Printer {
  // Target: the contract the client depends on.
  void printDoc(String doc);
}

class PrinterAdapter implements Printer {
  // Adapter: implements Target by translating to the Adaptee.
  final LegacyPrinter adaptee;
  PrinterAdapter(this.adaptee);

  @override
  void printDoc(String doc) {
    print('[Adapter] Client prints: $doc');
    print(adaptee.oldPrint(doc));
  }
}

void main() {
  // Client: talks only to the Target contract.
  Printer printer = PrinterAdapter(LegacyPrinter());
  printer.printDoc('Hello, docs!');
}
