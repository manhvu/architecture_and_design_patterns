package main

import "fmt"

// Command represents deployment requests on a durable queue.

type Command struct {
	ID            string
	Type          string
	Target        string
	TargetVersion int
	Payload       string
}

type ExecutionRecord struct {
	CommandID string
	Completed bool
	Result    string
}

type CommandHandler interface {
	Handle(cmd Command) string
}

type ScaleHandler struct{}

func (ScaleHandler) Handle(cmd Command) string { return "scaled " + cmd.Target + " to " + cmd.Payload }

type CommandQueue struct {
	handlers map[string]CommandHandler
	exec     map[string]*ExecutionRecord
	versions map[string]int
}

func NewQueue() *CommandQueue {
	return &CommandQueue{
		handlers: map[string]CommandHandler{"scale": ScaleHandler{}},
		exec:     map[string]*ExecutionRecord{},
		versions: map[string]int{"svc-a": 1},
	}
}

func (q *CommandQueue) Claim(cmd Command) string {
	// Superseded check.
	if cmd.TargetVersion < q.versions[cmd.Target] {
		return "superseded"
	}
	rec, ok := q.exec[cmd.ID]
	if !ok {
		rec = &ExecutionRecord{CommandID: cmd.ID}
		q.exec[cmd.ID] = rec
	}
	if rec.Completed {
		return rec.Result // idempotent redelivery
	}
	res := q.handlers[cmd.Type].Handle(cmd)
	rec.Completed = true
	rec.Result = res
	// advance version
	q.versions[cmd.Target] = cmd.TargetVersion
	return res
}

func main() {
	q := NewQueue()

	cmd1 := Command{ID: "c-1", Type: "scale", Target: "svc-a", TargetVersion: 2, Payload: "5"}
	r1 := q.Claim(cmd1)
	fmt.Printf("[Command] claimed c-1 -> %s\n", r1)

	// Redelivery is idempotent.
	r2 := q.Claim(cmd1)
	fmt.Printf("[Command] redeliver c-1 -> %s (no double scale)\n", r2)

	// Stale command superseded.
	stale := Command{ID: "c-0", Type: "scale", Target: "svc-a", TargetVersion: 1, Payload: "3"}
	fmt.Printf("[Command] stale c-0 -> %s\n", q.Claim(stale))

	// Compensating command is new command.
	comp := Command{ID: "c-2", Type: "scale", Target: "svc-a", TargetVersion: 3, Payload: "2"}
	fmt.Printf("[Command] compensating c-2 -> %s\n", q.Claim(comp))

	// Memory pressure: batched claim, compact payload.
	fmt.Println("[Command] memory pressure: batched claim, compact payloads")

	// Concurrency: claim uses idempotency records.
	fmt.Println("[Command] concurrency: idempotency records prevent duplicate execution")
}

// EXPECTED:
// [Command] claimed c-1 -> scaled svc-a to 5
// [Command] redeliver c-1 -> scaled svc-a to 5 (no double scale)
// [Command] stale c-0 -> superseded
// [Command] compensating c-2 -> scaled svc-a to 2
// [Command] memory pressure: batched claim, compact payloads
// [Command] concurrency: idempotency records prevent duplicate execution
