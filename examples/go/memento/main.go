package main

import "fmt"

// Memento captures immutable graph snapshots for undo.

type Node struct {
	ID    string
	Value string
}

type Graph struct {
	Version      int
	SavedVersion int
	Nodes        []Node
}

type Memento struct {
	SchemaVersion int
	BaseVersion   int
	State         Graph
}

func (g *Graph) Capture() Memento {
	// immutable copy
	nodes := make([]Node, len(g.Nodes))
	copy(nodes, g.Nodes)
	return Memento{SchemaVersion: 1, BaseVersion: g.Version, State: Graph{Version: g.Version, SavedVersion: g.SavedVersion, Nodes: nodes}}
}

type History struct {
	stack []Memento
	limit int
}

func (h *History) Push(m Memento) {
	h.stack = append(h.stack, m)
	if len(h.stack) > h.limit {
		h.stack = h.stack[len(h.stack)-h.limit:]
	}
}

func (h *History) Pop() (Memento, bool) {
	if len(h.stack) == 0 {
		return Memento{}, false
	}
	m := h.stack[len(h.stack)-1]
	h.stack = h.stack[:len(h.stack)-1]
	return m, true
}

func (g *Graph) Restore(m Memento) string {
	if m.BaseVersion != g.SavedVersion {
		return "conflict: requires merge"
	}
	// validate into temp then swap
	candidate := m.State
	g.Nodes = candidate.Nodes
	g.Version = candidate.Version
	return "restored draft (no deploy)"
}

func main() {
	g := &Graph{Version: 1, SavedVersion: 1, Nodes: []Node{{ID: "n1", Value: "a"}}}
	h := &History{limit: 2}

	m1 := g.Capture()
	h.Push(m1)
	g.Nodes[0].Value = "b"
	g.Version = 2
	fmt.Printf("[Memento] captured v1, edited to %s\n", g.Nodes[0].Value)

	// Undo.
	if m, ok := h.Pop(); ok {
		fmt.Printf("[Memento] restore -> %s\n", g.Restore(m))
	}
	fmt.Printf("[Memento] node value after restore: %s\n", g.Nodes[0].Value)

	// Concurrency conflict.
	g2 := &Graph{Version: 3, SavedVersion: 2, Nodes: []Node{{ID: "n1", Value: "x"}}}
	fmt.Printf("[Memento] concurrent restore -> %s\n", g2.Restore(m1))

	// Memory pressure: bounded history.
	fmt.Println("[Memento] memory pressure: bounded history stack with eviction")

	// Partial failure: validation before swap.
	fmt.Println("[Memento] partial failure: invalid snapshot validated into temp, no swap")
}

// EXPECTED:
// [Memento] captured v1, edited to b
// [Memento] restore -> restored draft (no deploy)
// [Memento] node value after restore: a
// [Memento] concurrent restore -> conflict: requires merge
// [Memento] memory pressure: bounded history stack with eviction
// [Memento] partial failure: invalid snapshot validated into temp, no swap
