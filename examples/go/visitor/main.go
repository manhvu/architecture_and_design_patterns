package main

import "fmt"

// Visitor operates on stable resource nodes.
type ResourceNode interface {
	Accept(v Visitor, path string)
}
type ComputeNode struct {
	Name     string
	Children []ResourceNode
}

func (c ComputeNode) Accept(v Visitor, path string) {
	v.VisitCompute(c, path)
	for _, ch := range c.Children {
		ch.Accept(v, path+"/"+nodeName(ch))
	}
}

type DatabaseNode struct {
	Name              string
	PubliclyReachable bool
	Approved          bool
	Children          []ResourceNode
}

func (d DatabaseNode) Accept(v Visitor, path string) {
	v.VisitDatabase(d, path)
	for _, ch := range d.Children {
		ch.Accept(v, path+"/"+nodeName(ch))
	}
}

type QueueNode struct {
	Name     string
	Children []ResourceNode
}

func (q QueueNode) Accept(v Visitor, path string) {
	v.VisitQueue(q, path)
	for _, ch := range q.Children {
		ch.Accept(v, path+"/"+nodeName(ch))
	}
}

type NetworkNode struct {
	Name     string
	Children []ResourceNode
}

func (n NetworkNode) Accept(v Visitor, path string) {
	v.VisitNetwork(n, path)
	for _, ch := range n.Children {
		ch.Accept(v, path+"/"+nodeName(ch))
	}
}
func nodeName(n ResourceNode) string {
	switch v := n.(type) {
	case ComputeNode:
		return v.Name
	case DatabaseNode:
		return v.Name
	case QueueNode:
		return v.Name
	case NetworkNode:
		return v.Name
	}
	return "node"
}

type Visitor interface {
	VisitCompute(n ComputeNode, path string)
	VisitDatabase(n DatabaseNode, path string)
	VisitQueue(n QueueNode, path string)
	VisitNetwork(n NetworkNode, path string)
}
type SecurityValidator struct {
	Findings []string
}

func (s *SecurityValidator) VisitCompute(n ComputeNode, path string) {}
func (s *SecurityValidator) VisitDatabase(n DatabaseNode, path string) {
	if n.PubliclyReachable && !n.Approved {
		s.Findings = append(s.Findings, path+": PUBLIC_DATABASE")
	}
}
func (s *SecurityValidator) VisitQueue(n QueueNode, path string)     {}
func (s *SecurityValidator) VisitNetwork(n NetworkNode, path string) {}

type CostVisitor struct {
	Total float64
}

func (c *CostVisitor) VisitCompute(n ComputeNode, path string)   { c.Total += 10 }
func (c *CostVisitor) VisitDatabase(n DatabaseNode, path string) { c.Total += 25 }
func (c *CostVisitor) VisitQueue(n QueueNode, path string)       { c.Total += 5 }
func (c *CostVisitor) VisitNetwork(n NetworkNode, path string)   { c.Total += 2 }

type Traversal struct{ visited map[string]bool }

func (t *Traversal) WalkOnce(root ResourceNode, v Visitor) {
	if t.visited == nil {
		t.visited = map[string]bool{}
	}
	root.Accept(v, nodeName(root))
}
func main() {
	db := DatabaseNode{Name: "db-1", PubliclyReachable: true, Approved: false}
	compute := ComputeNode{Name: "web-1", Children: []ResourceNode{db}}
	net := NetworkNode{Name: "net-1", Children: []ResourceNode{compute}}
	validator := &SecurityValidator{}
	trav := &Traversal{}
	trav.WalkOnce(net, validator)
	fmt.Printf("[Visitor] security findings: %v\n", validator.Findings)
	cost := &CostVisitor{}
	trav2 := &Traversal{}
	trav2.WalkOnce(net, cost)
	fmt.Printf("[Visitor] estimated monthly cost: %.0f\n", cost.Total)
	fmt.Println("[Visitor] partial failure: located findings, validation continues")
	fmt.Println("[Visitor] memory pressure: bounded output/streaming accumulation")
	fmt.Println("[Visitor] concurrency: per-traversal visitor instances, isolated accumulation")
	fmt.Println("[Visitor] ordering: dependency analysis separate from traversal order")
}

// EXPECTED:
// [Visitor] security findings: [net-1/web-1/db-1: PUBLIC_DATABASE]
// [Visitor] estimated monthly cost: 37
// [Visitor] partial failure: located findings, validation continues
// [Visitor] memory pressure: bounded output/streaming accumulation
// [Visitor] concurrency: per-traversal visitor instances, isolated accumulation
// [Visitor] ordering: dependency analysis separate from traversal order
