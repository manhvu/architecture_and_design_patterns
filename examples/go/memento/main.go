package main

import "fmt"

// Originator = Editor (makes/restores). Memento = Snapshot (opaque to others).
// Caretaker = history variable in main, stored without inspection.
type Snapshot struct{ text string }

type Editor struct{ text string }

func (e *Editor) Type(text string) { e.text = text }

// Originator: only Editor packs and unpacks the snapshot.
func (e *Editor) Save() Snapshot     { return Snapshot{text: e.text} }
func (e *Editor) Restore(s Snapshot) { e.text = s.text }
func (e *Editor) Text() string       { return e.text }

func main() {
	editor := &Editor{}
	editor.Type("Hello")
	fmt.Printf("[Memento] Draft: %s\n", editor.Text())
	snap := editor.Save()
	editor.Type("Hello World")
	fmt.Printf("[Memento] Draft: %s\n", editor.Text())
	editor.Restore(snap)
	fmt.Printf("[Memento] Restored: %s\n", editor.Text())
}
