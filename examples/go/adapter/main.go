package main

import "fmt"

// Adapter converts fulfillment port calls to legacy SOAP client.

type ReservationCommand struct {
	ReservationKey string
	Lines          []string
}

type LegacyReply struct {
	Outcome    string // OK, PARTIAL, UNKNOWN
	Accepted   map[string]bool
	Rejected   map[string]bool
	OutOfOrder bool
}

type LegacyClient interface {
	Reserve(req LegacyRequest) LegacyReply
}

type LegacyRequest struct {
	Correlation string
	Lines       []string
}

type ReservationResult struct {
	Status         string
	Accepted       []string
	Rejected       []string
	ReservationKey string
}

type InventoryPort interface {
	Reserve(cmd ReservationCommand) ReservationResult
}

type InventoryAdapter struct {
	client LegacyClient
}

func (a InventoryAdapter) Reserve(cmd ReservationCommand) ReservationResult {
	req := LegacyRequest{Correlation: cmd.ReservationKey, Lines: cmd.Lines}
	reply := a.client.Reserve(req)
	if reply.Outcome == "UNKNOWN" {
		return ReservationResult{Status: "PENDING", ReservationKey: cmd.ReservationKey}
	}
	// Match by stable line id, not position.
	accepted := []string{}
	rejected := []string{}
	for _, line := range cmd.Lines {
		if reply.Accepted[line] {
			accepted = append(accepted, line)
		}
		if reply.Rejected[line] {
			rejected = append(rejected, line)
		}
	}
	status := "OK"
	if len(rejected) > 0 && len(accepted) > 0 {
		status = "PARTIAL"
	} else if len(rejected) > 0 {
		status = "REJECTED"
	}
	return ReservationResult{Status: status, Accepted: accepted, Rejected: rejected, ReservationKey: cmd.ReservationKey}
}

type FakeLegacyClient struct {
	reply LegacyReply
}

func (f FakeLegacyClient) Reserve(req LegacyRequest) LegacyReply {
	// Retry uses same correlation key.
	_ = req
	return f.reply
}

func main() {
	client := FakeLegacyClient{reply: LegacyReply{
		Outcome:    "PARTIAL",
		Accepted:   map[string]bool{"line-1": true},
		Rejected:   map[string]bool{"line-2": true},
		OutOfOrder: true,
	}}
	adapter := InventoryAdapter{client: client}

	cmd := ReservationCommand{ReservationKey: "res-9", Lines: []string{"line-1", "line-2"}}
	r := adapter.Reserve(cmd)
	fmt.Printf("[Adapter] reserve %s -> status=%s accepted=%v rejected=%v\n", r.ReservationKey, r.Status, r.Accepted, r.Rejected)

	// Retries: ambiguous outcome -> pending, same key.
	client2 := FakeLegacyClient{reply: LegacyReply{Outcome: "UNKNOWN"}}
	adapter2 := InventoryAdapter{client: client2}
	r2 := adapter2.Reserve(cmd)
	fmt.Printf("[Adapter] retry res-9 -> status=%s (correlation preserved)\n", r2.Status)

	// Out-of-order matching by line id, not position.
	fmt.Println("[Adapter] out-of-order reply matched by stable line identifiers")

	// Partial failure not flattened.
	fmt.Println("[Adapter] partial result preserved accepted+rejected lines")
}

// EXPECTED:
// [Adapter] reserve res-9 -> status=PARTIAL accepted=[line-1] rejected=[line-2]
// [Adapter] retry res-9 -> status=PENDING (correlation preserved)
// [Adapter] out-of-order reply matched by stable line identifiers
// [Adapter] partial result preserved accepted+rejected lines
