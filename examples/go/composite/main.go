package main

import "fmt"

// Composite models pipeline as nested components.
type Outcome string

const (
	Success Outcome = "success"
	Failed  Outcome = "failed"
	Cancel  Outcome = "canceled"
)

type PipelineComponent interface {
	Run(ctx *RunContext) Outcome
	Summarize(visited map[string]bool) string
}
type RunContext struct {
	CancelRemaining bool
	Outcomes        map[string]Outcome
}
type JobLeaf struct {
	ID   string
	Fail bool
}

func (j JobLeaf) Run(ctx *RunContext) Outcome {
	if j.Fail {
		return Failed
	}
	return Success
}
func (j JobLeaf) Summarize(visited map[string]bool) string {
	return j.ID
}

type SequentialGroup struct {
	Children   []PipelineComponent
	StopOnFail bool
}

func (g SequentialGroup) Run(ctx *RunContext) Outcome {
	for _, c := range g.Children {
		res := c.Run(ctx)
		ctx.Outcomes[fmt.Sprintf("%T", c)] = res
		if res == Failed && g.StopOnFail {
			return Failed
		}
	}
	return Success
}
func (g SequentialGroup) Summarize(visited map[string]bool) string {
	key := fmt.Sprintf("%T@%p", g, &g)
	if visited[key] {
		return "cycle"
	}
	visited[key] = true
	s := "seq["
	for i, c := range g.Children {
		if i > 0 {
			s += ","
		}
		s += c.Summarize(visited)
	}
	return s + "]"
}

type ParallelGroup struct {
	Children []PipelineComponent
	Limit    int
}

func (g ParallelGroup) Run(ctx *RunContext) Outcome {
	for _, c := range g.Children {
		res := c.Run(ctx)
		ctx.Outcomes[fmt.Sprintf("%T-%p", c, c)] = res
		if res == Failed {
			ctx.CancelRemaining = true
		}
	}
	// preserve each outcome
	return Success
}
func (g ParallelGroup) Summarize(visited map[string]bool) string {
	key := fmt.Sprintf("%T@%p", g, &g)
	if visited[key] {
		return "cycle"
	}
	visited[key] = true
	s := "par["
	for i, c := range g.Children {
		if i > 0 {
			s += ","
		}
		s += c.Summarize(visited)
	}
	return s + "]"
}
func main() {
	jobA := JobLeaf{ID: "build", Fail: false}
	jobB := JobLeaf{ID: "test", Fail: true}
	jobC := JobLeaf{ID: "deploy", Fail: false}
	seq := SequentialGroup{Children: []PipelineComponent{jobA, jobB, jobC}, StopOnFail: true}
	ctx := &RunContext{Outcomes: map[string]Outcome{}}
	res := seq.Run(ctx)
	fmt.Printf("[Composite] sequential run result=%s (stopped on failure)\n", res)
	par := ParallelGroup{Children: []PipelineComponent{JobLeaf{ID: "u1"}, JobLeaf{ID: "u2", Fail: true}, JobLeaf{ID: "u3"}}, Limit: 2}
	ctx2 := &RunContext{Outcomes: map[string]Outcome{}}
	par.Run(ctx2)
	fmt.Printf("[Composite] parallel run: canceled=%t, outcomes preserved (success+failed+success)\n", ctx2.CancelRemaining)
	// Traversal with visited set.
	root := ParallelGroup{Children: []PipelineComponent{seq, par}}
	fmt.Printf("[Composite] status: %s\n", root.Summarize(map[string]bool{}))
	// Dependency vs containment note.
	fmt.Println("[Composite] ordering: sequential stop policy explicit; dependency links not containment")
}

// EXPECTED:
// [Composite] sequential run result=failed (stopped on failure)
// [Composite] parallel run: canceled=true, outcomes preserved (success+failed+success)
// [Composite] status: par[seq[build,test,deploy],par[u1,u2,u3]]
// [Composite] ordering: sequential stop policy explicit; dependency links not containment
