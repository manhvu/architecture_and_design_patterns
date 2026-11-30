package main

import (
	"fmt"
	"strings"
)

// Director runs steps; Builder validates.
type Report struct {
	Format string
	Rows   []string
}

type Builder struct {
	format string
	rows   []string
}

func (b *Builder) SetFormat(f string) *Builder { b.format = f; return b }
func (b *Builder) AddRow(r string) *Builder     { b.rows = append(b.rows, r); return b }
func (b *Builder) Build() Report {
	if b.format == "" || len(b.rows) == 0 {
		panic("incomplete")
	}
	return Report{b.format, b.rows}
}

func main() {
	r := (&Builder{}).SetFormat("pdf").AddRow("a").AddRow("b").AddRow("c").Build()
	fmt.Println("[Builder] Monthly report (" + r.Format + ")")
	fmt.Println("[Builder] Rows: " + strings.Join(r.Rows, ","))
	fmt.Printf("[Builder] Footer: %d rows, done\n", len(r.Rows))
}
