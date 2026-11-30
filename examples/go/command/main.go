package main

import "fmt"

// Invoker = Remote. Command = on/off closures with undo. Receiver = Light.
type Light struct{ isOn bool }

func (l *Light) On()  { l.isOn = true }
func (l *Light) Off() { l.isOn = false }

type Command struct {
	Run  func()
	Undo func()
}

type Remote struct{ history []Command }

func (r *Remote) Press(c Command) {
	c.Run()
	r.history = append(r.history, c)
}

func (r *Remote) UndoLast() {
	if len(r.history) == 0 {
		return
	}
	r.history[len(r.history)-1].Undo()
	r.history = r.history[:len(r.history)-1]
}

func state(on bool) string {
	if on {
		return "ON"
	}
	return "OFF"
}

func main() {
	light := &Light{}
	remote := &Remote{}
	remote.Press(Command{Run: light.On, Undo: light.Off})
	fmt.Printf("[Command] Light is %s\n", state(light.isOn))
	remote.UndoLast()
	fmt.Printf("[Command] Undo: light is %s\n", state(light.isOn))
}
