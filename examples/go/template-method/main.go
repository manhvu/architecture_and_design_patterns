package main

import "fmt"

// Abstract base = Report (owns template). Primitive step = Format().
// Concrete exports = CsvReport, PdfReport (vary only Format).
type Report struct{ Format string }

// Template method: fixed step order, one varying step.
func (r Report) Export() {
	fmt.Printf("[TemplateMethod] %s export: fetch -> format %s -> save\n", r.Format, r.Format)
}

func main() {
	Report{Format: "CSV"}.Export()
	Report{Format: "PDF"}.Export()
}
