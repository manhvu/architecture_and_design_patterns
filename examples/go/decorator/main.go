package main

import "fmt"

// Component = Coffee. ConcreteComponent = BlackCoffee.
// Decorators = Milk, Sugar wrap an inner coffee and extend it.
type Coffee interface {
	// Component: the shared drink contract.
	Describe() string
	Cost() int
}

// BlackCoffee is the ConcreteComponent: the plain base drink.
type BlackCoffee struct{}

func (BlackCoffee) Describe() string { return "Black coffee" }
func (BlackCoffee) Cost() int        { return 2 }

// Milk is a Decorator: wraps any coffee, extending description and cost.
type Milk struct{ Inner Coffee }

func (m Milk) Describe() string { return m.Inner.Describe() + ", milk" }
func (m Milk) Cost() int        { return m.Inner.Cost() + 1 }

// Sugar is a Decorator: wraps any coffee, extending description and cost.
type Sugar struct{ Inner Coffee }

func (s Sugar) Describe() string { return s.Inner.Describe() + ", sugar" }
func (s Sugar) Cost() int       { return s.Inner.Cost() }

func show(c Coffee) string {
	return fmt.Sprintf("[Decorator] %s: $%d", c.Describe(), c.Cost())
}

func main() {
	// Client stacks decorators around the base at runtime.
	plain := BlackCoffee{}
	loaded := Sugar{Milk{BlackCoffee{}}}
	fmt.Println(show(plain))
	fmt.Println(show(loaded))
}
