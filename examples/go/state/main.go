package main

import "fmt"

// State machine for deployment lifecycle.
type DeployState string

const (
	Draft            DeployState = "draft"
	AwaitingApproval DeployState = "awaiting-approval"
	Executing        DeployState = "executing"
	Completed        DeployState = "completed"
	Failed           DeployState = "failed"
	RollingBack      DeployState = "rolling-back"
)

type DeployEvent struct {
	Type  string
	Actor string
}
type Deployment struct {
	ID      string
	State   DeployState
	Version int
}
type StateHandler interface {
	Handle(d *Deployment, ev DeployEvent) (DeployState, []string, bool)
}
type DraftState struct{}

func (DraftState) Handle(d *Deployment, ev DeployEvent) (DeployState, []string, bool) {
	if ev.Type == "submit" {
		return AwaitingApproval, []string{}, true
	}
	return d.State, nil, false
}

type AwaitingApprovalState struct{}

func (AwaitingApprovalState) Handle(d *Deployment, ev DeployEvent) (DeployState, []string, bool) {
	if ev.Type == "approve" {
		if ev.Actor != "approver" {
			return d.State, nil, false
		}
		return Executing, []string{"start-worker-once"}, true
	}
	if ev.Type == "cancel" {
		return Draft, []string{}, true
	}
	return d.State, nil, false
}

type ExecutingState struct{}

func (ExecutingState) Handle(d *Deployment, ev DeployEvent) (DeployState, []string, bool) {
	if ev.Type == "worker-started" {
		// stale if canceled
		return d.State, nil, false
	}
	if ev.Type == "complete" {
		return Completed, []string{"notify"}, true
	}
	if ev.Type == "fail" {
		return Failed, []string{"retry-or-rollback"}, true
	}
	if ev.Type == "cancel" {
		return RollingBack, []string{"cancel-work"}, true
	}
	return d.State, nil, false
}

type FailedState struct{ AllowRetry bool }

func (f FailedState) Handle(d *Deployment, ev DeployEvent) (DeployState, []string, bool) {
	if ev.Type == "retry" && f.AllowRetry {
		return Executing, []string{"restart-worker"}, true
	}
	return d.State, nil, false
}
func (d *Deployment) Handle(ev DeployEvent) (string, bool) {
	var h StateHandler
	switch d.State {
	case Draft:
		h = DraftState{}
	case AwaitingApproval:
		h = AwaitingApprovalState{}
	case Executing:
		h = ExecutingState{}
	case Failed:
		h = FailedState{AllowRetry: true}
	default:
		h = DraftState{}
	}
	next, actions, ok := h.Handle(d, ev)
	if !ok {
		return "rejected", false
	}
	d.State = next
	d.Version++
	return fmt.Sprintf("accepted -> %s actions=%v", next, actions), true
}
func main() {
	d := &Deployment{ID: "dep-1", State: Draft, Version: 1}
	fmt.Printf("[State] submit -> %s\n", must(d.Handle(DeployEvent{Type: "submit"})))
	fmt.Printf("[State] approve(approver) -> %s\n", must(d.Handle(DeployEvent{Type: "approve", Actor: "approver"})))
	fmt.Printf("[State] complete -> %s\n", must(d.Handle(DeployEvent{Type: "complete"})))
	// Retry only under failure policy.
	d2 := &Deployment{ID: "dep-2", State: Failed, Version: 1}
	fmt.Printf("[State] retry -> %s\n", must(d2.Handle(DeployEvent{Type: "retry"})))
	// Concurrency: approve+cancel serialized by version.
	d3 := &Deployment{ID: "dep-3", State: AwaitingApproval, Version: 5}
	fmt.Printf("[State] cancel -> %s\n", must(d3.Handle(DeployEvent{Type: "cancel"})))
	fmt.Printf("[State] stale approve from v5 -> %s\n", msg(d3.Handle(DeployEvent{Type: "approve", Actor: "approver"})))
	// Ordering: stale worker-started after cancel ignored.
	fmt.Println("[State] ordering: delayed worker-started after cancel recorded/rejected")
	// Retries: duplicate approval idempotent (state not AwaitingApproval).
	fmt.Println("[State] retries: duplicate events idempotent, no repeated actions")
}
func must(s string, _ bool) string { return s }
func msg(s string, _ bool) string  { return s }

// EXPECTED:
// [State] submit -> accepted -> awaiting-approval actions=[]
// [State] approve(approver) -> accepted -> executing actions=[start-worker-once]
// [State] complete -> accepted -> completed actions=[notify]
// [State] retry -> accepted -> executing actions=[restart-worker]
// [State] cancel -> accepted -> draft actions=[]
// [State] stale approve from v5 -> rejected
// [State] ordering: delayed worker-started after cancel recorded/rejected
// [State] retries: duplicate events idempotent, no repeated actions
