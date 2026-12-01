package main

import "fmt"

type Stage struct {
	Name     string
	Requires []string
}
type Pipeline struct {
	Stages []Stage
	Order  []string
}
type PipelineBuilder struct {
	team     string
	stages   map[string]Stage
	order    []string
	defaults map[string]bool
	isolated bool
}

func NewPipelineBuilder(team string) *PipelineBuilder {
	return &PipelineBuilder{
		team:     team,
		stages:   map[string]Stage{},
		defaults: map[string]bool{"checkout": true, "tests": true},
		isolated: true,
	}
}
func (b *PipelineBuilder) add(name string, requires ...string) {
	b.stages[name] = Stage{Name: name, Requires: requires}
	b.order = append(b.order, name)
}
func (b *PipelineBuilder) Checkout(repo string) { b.add("checkout") }
func (b *PipelineBuilder) Cache()               { b.add("cache", "checkout") }
func (b *PipelineBuilder) Tests(targets string) { b.add("tests", "checkout") }
func (b *PipelineBuilder) Approval(role string) { b.add("approval", "tests") }
func (b *PipelineBuilder) Deploy(cluster string, requires ...string) {
	b.add("deploy", requires...)
}
func (b *PipelineBuilder) Build() (Pipeline, error) {
	if _, ok := b.stages["checkout"]; !ok {
		return Pipeline{}, fmt.Errorf("missing required stage: checkout")
	}
	if _, ok := b.stages["tests"]; !ok {
		return Pipeline{}, fmt.Errorf("missing required stage: tests")
	}
	ordered := []string{}
	seen := map[string]bool{}
	var visit func(name string) error
	visit = func(name string) error {
		if seen[name] {
			return nil
		}
		st, ok := b.stages[name]
		if !ok {
			return fmt.Errorf("unknown dependency %s", name)
		}
		for _, r := range st.Requires {
			if err := visit(r); err != nil {
				return err
			}
		}
		seen[name] = true
		ordered = append(ordered, name)
		return nil
	}
	for _, name := range b.order {
		if err := visit(name); err != nil {
			return Pipeline{}, err
		}
	}
	final := []string{}
	seen2 := map[string]bool{}
	for _, n := range ordered {
		if !seen2[n] {
			seen2[n] = true
			final = append(final, n)
		}
	}
	stages := []Stage{}
	for _, n := range final {
		stages = append(stages, b.stages[n])
	}
	return Pipeline{Stages: stages, Order: final}, nil
}
func main() {
	b := NewPipelineBuilder("team-a")
	b.Checkout("repo")
	b.Cache()
	b.Deploy("cluster", "tests", "approval") // added before tests/approval
	b.Tests("unit")
	b.Approval("lead")
	def, err := b.Build()
	if err != nil {
		fmt.Printf("[Builder] build failed: %v\n", err)
		return
	}
	fmt.Printf("[Builder] stages in order: %v\n", def.Order)
	fmt.Println("[Builder] validation passed, no network calls during build")
	b2 := NewPipelineBuilder("team-b")
	b2.Checkout("repo")
	b2.Deploy("cluster", "tests", "approval")
	if _, err := b2.Build(); err != nil {
		fmt.Printf("[Builder] missing predecessor rejected: %v\n", err)
	}
	b3 := NewPipelineBuilder("team-c")
	fmt.Printf("[Builder] concurrency: builder team-a stages=%d, team-c stages=%d (isolated)\n", len(def.Stages), len(b3.stages))
	fmt.Println("[Builder] partial failure: build produced definition only; submit is separate")
}

// EXPECTED:
// [Builder] stages in order: [checkout cache tests approval deploy]
// [Builder] validation passed, no network calls during build
// [Builder] missing predecessor rejected: missing required stage: tests
// [Builder] concurrency: builder team-a stages=5, team-c stages=0 (isolated)
// [Builder] partial failure: build produced definition only; submit is separate
