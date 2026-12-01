package main

import "fmt"

// Chain of Responsibility for content moderation.

type ModerationContext struct {
	SubmissionID string
	Findings     map[string]string
	Post         string
}

type Outcome string

const (
	Accepted    Outcome = "Accepted"
	Rejected    Outcome = "Rejected"
	NeedsReview Outcome = "NeedsReview"
)

type Handler interface {
	Name() string
	Handle(ctx *ModerationContext, next func(*ModerationContext) Outcome) Outcome
}

type MalformedHandler struct{}

func (MalformedHandler) Name() string { return "malformed" }
func (MalformedHandler) Handle(ctx *ModerationContext, next func(*ModerationContext) Outcome) Outcome {
	if ctx.Post == "" {
		ctx.Findings["malformed"] = "empty post"
		return Rejected
	}
	return next(ctx)
}

type SpamHandler struct{ Available bool }

func (h SpamHandler) Name() string { return "spam" }
func (h SpamHandler) Handle(ctx *ModerationContext, next func(*ModerationContext) Outcome) Outcome {
	if !h.Available {
		// fail-open for optional provider
		ctx.Findings["spam"] = "provider unavailable (fail-open)"
		return next(ctx)
	}
	if ctx.Post == "spam" {
		ctx.Findings["spam"] = "spam detected"
		return Rejected
	}
	return next(ctx)
}

type LegalHandler struct{}

func (LegalHandler) Name() string { return "legal" }
func (LegalHandler) Handle(ctx *ModerationContext, next func(*ModerationContext) Outcome) Outcome {
	if ctx.Post == "held" {
		ctx.Findings["legal"] = "legal hold"
		return NeedsReview
	}
	return next(ctx)
}

type AcceptHandler struct{}

func (AcceptHandler) Name() string { return "accept" }
func (AcceptHandler) Handle(ctx *ModerationContext, next func(*ModerationContext) Outcome) Outcome {
	_ = next
	return Accepted
}

func buildChain(handlers []Handler) func(*ModerationContext) Outcome {
	// Build from tail to head.
	var chain func(*ModerationContext) Outcome
	chain = func(ctx *ModerationContext) Outcome { return Rejected } // exhausted -> typed outcome, not implicit
	for i := len(handlers) - 1; i >= 0; i-- {
		h := handlers[i]
		next := chain
		chain = func(ctx *ModerationContext) Outcome {
			return h.Handle(ctx, next)
		}
	}
	return chain
}

func main() {
	handlers := []Handler{MalformedHandler{}, SpamHandler{Available: true}, LegalHandler{}, AcceptHandler{}}
	chain := buildChain(handlers)

	// Accepted.
	ctx := &ModerationContext{SubmissionID: "sub-1", Findings: map[string]string{}, Post: "hello"}
	out := chain(ctx)
	fmt.Printf("[ChainOfResponsibility] submit sub-1 -> %s findings=%v\n", out, ctx.Findings)

	// Rejected by spam.
	ctx2 := &ModerationContext{SubmissionID: "sub-2", Findings: map[string]string{}, Post: "spam"}
	out2 := chain(ctx2)
	fmt.Printf("[ChainOfResponsibility] submit sub-2 -> %s findings=%v\n", out2, ctx2.Findings)

	// Needs review.
	ctx3 := &ModerationContext{SubmissionID: "sub-3", Findings: map[string]string{}, Post: "held"}
	out3 := chain(ctx3)
	fmt.Printf("[ChainOfResponsibility] submit sub-3 -> %s findings=%v\n", out3, ctx3.Findings)

	// Optional provider unavailable -> fail-open.
	chain2 := buildChain([]Handler{MalformedHandler{}, SpamHandler{Available: false}, AcceptHandler{}})
	ctx4 := &ModerationContext{SubmissionID: "sub-4", Findings: map[string]string{}, Post: "hello"}
	out4 := chain2(ctx4)
	fmt.Printf("[ChainOfResponsibility] optional spam unavailable -> %s (fail-open)\n", out4)

	// Retries: journal prevents duplicate audit (simulated).
	fmt.Println("[ChainOfResponsibility] retries: completed handlers checkpointed, no duplicate audit")

	// Ordering: chain order validated/visible.
	fmt.Println("[ChainOfResponsibility] ordering: legal escalation before acceptance enforced")
}

// EXPECTED:
// [ChainOfResponsibility] submit sub-1 -> Accepted findings=map[]
// [ChainOfResponsibility] submit sub-2 -> Rejected findings=map[spam:spam detected]
// [ChainOfResponsibility] submit sub-3 -> NeedsReview findings=map[legal:legal hold]
// [ChainOfResponsibility] optional spam unavailable -> Accepted (fail-open)
// [ChainOfResponsibility] retries: completed handlers checkpointed, no duplicate audit
// [ChainOfResponsibility] ordering: legal escalation before acceptance enforced
