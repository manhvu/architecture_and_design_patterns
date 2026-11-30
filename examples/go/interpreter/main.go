package main

import "fmt"

// Terminal expressions: Number, Variable. Nonterminal: Add.
// Context = map[string]int with x = 4.
type Context map[string]int

type Expr interface {
	Eval(ctx Context) int
}

type Number struct{ Value int }

func (n Number) Eval(ctx Context) int { return n.Value }

type Variable struct{ Name string }

func (v Variable) Eval(ctx Context) int { return ctx[v.Name] }

type Add struct{ Left, Right Expr }

func (a Add) Eval(ctx Context) int { return a.Left.Eval(ctx) + a.Right.Eval(ctx) }

func main() {
	expr := Add{Left: Number{Value: 3}, Right: Variable{Name: "x"}}
	fmt.Printf("[Interpreter] 3 + x = %d\n", expr.Eval(Context{"x": 4}))
}
