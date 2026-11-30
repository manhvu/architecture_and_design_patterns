package main

import "fmt"

// Handler chain: Level1 -> Level2. Client sends to the head only.
type Handler interface {
	Handle(severity int)
}

type Level1 struct{ Next Handler }

func (l Level1) Handle(severity int) {
	if severity <= 1 {
		fmt.Printf("[ChainOfResponsibility] Level1 handled ticket (severity %d)\n", severity)
		return
	}
	fmt.Printf("[ChainOfResponsibility] Level1 passing ticket (severity %d)\n", severity)
	l.Next.Handle(severity)
}

type Level2 struct{}

func (Level2) Handle(severity int) {
	fmt.Printf("[ChainOfResponsibility] Level2 handled ticket (severity %d)\n", severity)
}

func main() {
	Level1{Next: Level2{}}.Handle(2)
}
