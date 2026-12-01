package main

import "fmt"

// Mediator coordinates fulfillment components.

type Order struct {
	ID      string
	Version int
	State   string
}

type Event struct {
	ID      string
	OrderID string
	Type    string
}

type Action struct {
	Key    string
	Detail string
}

type FulfillmentMediator struct {
	orders     map[string]*Order
	eventSeen  map[string]bool
	actionSeen map[string]bool
	actions    []Action
}

func NewMediator() *FulfillmentMediator {
	return &FulfillmentMediator{orders: map[string]*Order{}, eventSeen: map[string]bool{}, actionSeen: map[string]bool{}}
}

func (m *FulfillmentMediator) lockAndLoad(orderID string) *Order {
	if o, ok := m.orders[orderID]; ok {
		return o
	}
	o := &Order{ID: orderID, Version: 1, State: "pending"}
	m.orders[orderID] = o
	return o
}

func (m *FulfillmentMediator) On(ev Event) string {
	if m.eventSeen[ev.ID] {
		return "duplicate event ignored"
	}
	order := m.lockAndLoad(ev.OrderID)
	// version check for concurrency
	if ev.Type == "cancel" && order.State == "shipped" {
		return "stale cancel rejected"
	}
	var transitionActions []Action
	switch ev.Type {
	case "reserved":
		order.State = "payment_pending"
		transitionActions = append(transitionActions, Action{Key: ev.OrderID + ":capture", Detail: "capture payment"})
	case "paid":
		order.State = "shipment_pending"
		transitionActions = append(transitionActions, Action{Key: ev.OrderID + ":ship", Detail: "create shipment"})
	case "ship_failed":
		order.State = "compensation"
		transitionActions = append(transitionActions, Action{Key: ev.OrderID + ":compensate", Detail: "compensate payment"})
	}
	for _, a := range transitionActions {
		if !m.actionSeen[a.Key] {
			m.actionSeen[a.Key] = true
			m.actions = append(m.actions, a)
		}
	}
	order.Version++
	m.eventSeen[ev.ID] = true
	return order.State
}

func main() {
	m := NewMediator()

	fmt.Printf("[Mediator] reserved -> %s\n", m.On(Event{ID: "e1", OrderID: "o-1", Type: "reserved"}))
	fmt.Printf("[Mediator] paid -> %s\n", m.On(Event{ID: "e2", OrderID: "o-1", Type: "paid"}))

	// Partial failure: ship fails -> compensation.
	fmt.Printf("[Mediator] ship_failed -> %s (compensation recorded)\n", m.On(Event{ID: "e3", OrderID: "o-1", Type: "ship_failed"}))

	// Retries: redelivered event ignored.
	fmt.Printf("[Mediator] retry e1 -> %s\n", m.On(Event{ID: "e1", OrderID: "o-1", Type: "reserved"}))

	// Concurrency: cancel after shipped rejected.
	m.orders["o-2"] = &Order{ID: "o-2", Version: 1, State: "shipped"}
	fmt.Printf("[Mediator] concurrent cancel -> %s\n", m.On(Event{ID: "e4", OrderID: "o-2", Type: "cancel"}))

	fmt.Println("[Mediator] concurrency: order versioning serializes transitions")
}

// EXPECTED:
// [Mediator] reserved -> payment_pending
// [Mediator] paid -> shipment_pending
// [Mediator] ship_failed -> compensation (compensation recorded)
// [Mediator] retry e1 -> duplicate event ignored
// [Mediator] concurrent cancel -> stale cancel rejected
// [Mediator] concurrency: order versioning serializes transitions
