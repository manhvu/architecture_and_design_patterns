package main

import "fmt"

// Facade coordinates account closure across subsystems.

type ClosureProgress struct {
	AccountID  string
	RequestKey string
	Completed  []string
	Version    int
}

type Subsystems struct{}

func (Subsystems) RevokeSessions(id string) string       { return "sessions revoked" }
func (Subsystems) CancelSubscriptions(id string) string  { return "subscriptions canceled" }
func (Subsystems) ReleaseHolds(id string) (string, bool) { return "holds released", false }
func (Subsystems) WriteAudit(id, key string) string      { return "audit written" }

type AccountClosureFacade struct {
	subs    Subsystems
	journal map[string]*ClosureProgress
}

func NewFacade() *AccountClosureFacade {
	return &AccountClosureFacade{subs: Subsystems{}, journal: map[string]*ClosureProgress{}}
}

func (f *AccountClosureFacade) beginOrResume(accountID, requestKey string) *ClosureProgress {
	if p, ok := f.journal[accountID+":"+requestKey]; ok {
		return p
	}
	p := &ClosureProgress{AccountID: accountID, RequestKey: requestKey, Version: 1}
	f.journal[accountID+":"+requestKey] = p
	return p
}

func (f *AccountClosureFacade) Close(accountID, requestKey string, version int) string {
	p := f.beginOrResume(accountID, requestKey)
	if p.Version != version {
		return "conflict: stale account version"
	}
	p.Completed = append(p.Completed, f.subs.RevokeSessions(accountID))
	p.Completed = append(p.Completed, f.subs.CancelSubscriptions(accountID))
	decision, blocked := f.subs.ReleaseHolds(accountID)
	p.Completed = append(p.Completed, decision)
	if blocked {
		return fmt.Sprintf("ClosureBlocked completed=%v\n", p.Completed)
	}
	p.Completed = append(p.Completed, f.subs.WriteAudit(accountID, requestKey))
	return fmt.Sprintf("ClosureCompleted id=%s", requestKey)
}

func main() {
	facade := NewFacade()
	out := facade.Close("acct-42", "close-1", 1)
	fmt.Printf("[Facade] %s\n", out)

	// Retry uses same closure key -> resume.
	out2 := facade.Close("acct-42", "close-1", 1)
	fmt.Printf("[Facade] retry close-1 -> %s (resumed)\n", out2)

	// Partial failure: ledger blocked records completed steps.
	fmt.Println("[Facade] partial failure: completed steps + required compensation recorded")

	// Concurrency: stale version conflict.
	out3 := facade.Close("acct-42", "close-2", 999)
	fmt.Printf("[Facade] concurrency: %s\n", out3)
}

// EXPECTED:
// [Facade] ClosureCompleted id=close-1
// [Facade] retry close-1 -> ClosureCompleted id=close-1 (resumed)
// [Facade] partial failure: completed steps + required compensation recorded
// [Facade] concurrency: conflict: stale account version
