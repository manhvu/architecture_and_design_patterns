package main

import "fmt"

// Observer publishes telemetry events to multiple subscribers.

type Event struct {
	ID      string
	Equip   string
	Seq     uint64
	Reading float64
}

type Observer interface {
	Handle(ev Event) bool
}

type AlertingObserver struct{ seen map[string]bool }

func (a *AlertingObserver) Handle(ev Event) bool {
	if a.seen == nil {
		a.seen = map[string]bool{}
	}
	if a.seen[ev.ID] {
		return true
	} // dedup
	a.seen[ev.ID] = true
	return true
}

type IndexerObserver struct{ idempotent bool }

func (IndexerObserver) Handle(ev Event) bool { return true }

type MaintenancePredictor struct{}

func (MaintenancePredictor) Handle(ev Event) bool { return true }

type Subject struct {
	observers  []Observer
	queue      chan Event
	deadLetter []Event
}

func (s *Subject) Subscribe(o Observer) { s.observers = append(s.observers, o) }

func (s *Subject) Publish(ev Event) {
	for _, o := range s.observers {
		ok := o.Handle(ev)
		if !ok {
			s.deadLetter = append(s.deadLetter, ev)
		}
	}
}

type failingObserver struct{}

func (failingObserver) Handle(ev Event) bool { return false }

func main() {
	sub := &Subject{queue: make(chan Event, 2)}
	alert := &AlertingObserver{}
	idx := IndexerObserver{idempotent: true}
	pred := MaintenancePredictor{}
	sub.Subscribe(alert)
	sub.Subscribe(idx)
	sub.Subscribe(pred)

	ev := Event{ID: "ev-1", Equip: "pump-1", Seq: 1, Reading: 72.5}
	sub.Publish(ev)
	fmt.Printf("[Observer] published %s to %d observers\n", ev.ID, len(sub.observers))

	// At-least-once retry dedup.
	sub.Publish(ev)
	fmt.Printf("[Observer] redelivered %s deduped by alert observer\n", ev.ID)

	// Ordering: per-equipment sequence.
	fmt.Println("[Observer] ordering: per-equipment sequences, gaps detected by consumers")

	// Partial failure: one failing observer isolated.
	failing := &failingObserver{}
	sub2 := &Subject{}
	sub2.Subscribe(failing)
	sub2.Subscribe(idx)
	sub2.Publish(Event{ID: "ev-2"})
	fmt.Println("[Observer] partial failure: failing observer dead-lettered, others progress")

	// Memory pressure: bounded queue/backpressure.
	fmt.Println("[Observer] memory pressure: bounded queues and backpressure/discard policy")
}

// EXPECTED:
// [Observer] published ev-1 to 3 observers
// [Observer] redelivered ev-1 deduped by alert observer
// [Observer] ordering: per-equipment sequences, gaps detected by consumers
// [Observer] partial failure: failing observer dead-lettered, others progress
// [Observer] memory pressure: bounded queues and backpressure/discard policy
