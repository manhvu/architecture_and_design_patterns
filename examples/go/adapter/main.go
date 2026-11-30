package main

import "fmt"

// Target = Printer interface. Adaptee = LegacyPrinter with OldPrint.
// Adapter wraps Adaptee and implements Target by translating the call.
type Printer interface {
	// Target: the contract the client depends on.
	Print(doc string)
}

// LegacyPrinter is the Adaptee: old interface the client cannot use directly.
type LegacyPrinter struct{}

func (LegacyPrinter) OldPrint(text string) string {
	return fmt.Sprintf("[Adapter] Legacy printer printed: %s", text)
}

// PrinterAdapter is the Adapter: translates print(doc) to old_print(text).
type PrinterAdapter struct {
	Adaptee LegacyPrinter
}

func (a PrinterAdapter) Print(doc string) {
	fmt.Printf("[Adapter] Client prints: %s\n", doc)
	fmt.Println(a.Adaptee.OldPrint(doc))
}

func main() {
	// Client: talks only to the Target contract.
	var printer Printer = PrinterAdapter{}
	printer.Print("Hello, docs!")
}
