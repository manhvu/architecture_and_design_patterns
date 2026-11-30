package main

import "fmt"

// Prototype: clone base struct then tweak.
type Goblin struct {
	HP    int
	Speed int
}

func (g Goblin) Clone() Goblin { return g }

func main() {
	base := Goblin{HP: 100, Speed: 10}
	fast := base.Clone()
	fast.Speed = 16
	strong := base.Clone()
	strong.HP = 140
	fmt.Printf("[Prototype] Base goblin hp=%d speed=%d\n", base.HP, base.Speed)
	fmt.Printf("[Prototype] Fast clone hp=%d speed=%d\n", fast.HP, fast.Speed)
	fmt.Printf("[Prototype] Strong clone hp=%d speed=%d\n", strong.HP, strong.Speed)
}
