package main

import "fmt"

// Elements = Circle, Square (each has Accept). Visitors = Area, Export.
// Client = main pairing shapes with visitors.
type Visitor interface {
	VisitCircle(c Circle)
	VisitSquare(s Square)
}

type Shape interface {
	Accept(v Visitor)
}

type Circle struct{ Radius float64 }

func (c Circle) Accept(v Visitor) { v.VisitCircle(c) }

type Square struct{ Side float64 }

func (s Square) Accept(v Visitor) { v.VisitSquare(s) }

type Area struct{}

func (Area) VisitCircle(c Circle) {
	fmt.Printf("[Visitor] Circle area = %.2f\n", 3.14*c.Radius*c.Radius)
}
func (Area) VisitSquare(s Square) {
	fmt.Printf("[Visitor] Square area = %g\n", s.Side*s.Side)
}

type Export struct{ Count int }

func (e *Export) VisitCircle(c Circle) { e.Count++ }
func (e *Export) VisitSquare(s Square) { e.Count++ }

func main() {
	shapes := []Shape{Circle{Radius: 2}, Square{Side: 4}}
	area := Area{}
	for _, s := range shapes {
		s.Accept(area)
	}
	export := &Export{}
	for _, s := range shapes {
		s.Accept(export)
	}
	fmt.Printf("[Visitor] Exported %d shapes\n", export.Count)
}
