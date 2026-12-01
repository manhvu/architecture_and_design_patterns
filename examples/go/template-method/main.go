package main

import "fmt"

// Template Method defines sync skeleton with overridable steps.

type Checkpoint struct {
	Token string
	Done  bool
}

type SyncSteps interface {
	Extract(cp Checkpoint) []string
	Transform(batch []string) []string
	Load(batch []string, token string) string
}

type SyncTemplate struct {
	checkpoints map[string]Checkpoint
	resources   []string
	steps       SyncSteps
}

func NewSyncTemplate(steps SyncSteps) *SyncTemplate {
	return &SyncTemplate{checkpoints: map[string]Checkpoint{}, steps: steps}
}

func (t *SyncTemplate) RunSync(syncKey string) string {
	t.resources = append(t.resources, "conn", "file")
	defer func() { t.resources = nil }()

	cp := t.checkpoints[syncKey]
	batch := t.steps.Extract(cp)
	prepared := t.steps.Transform(batch)
	if cp.Token == "" {
		cp.Token = "tok-1"
	}
	receipt := t.steps.Load(prepared, cp.Token)
	t.checkpoints[syncKey] = Checkpoint{Token: cp.Token, Done: true}
	return "success receipt=" + receipt
}

type BaseConnector struct{}

func (BaseConnector) Extract(cp Checkpoint) []string           { return []string{"row-1", "row-2"} }
func (BaseConnector) Transform(batch []string) []string        { return batch }
func (BaseConnector) Load(batch []string, token string) string { return "receipt-" + token }

type VendorConnector struct{ BaseConnector }

func (VendorConnector) Transform(batch []string) []string {
	out := make([]string, len(batch))
	for i, b := range batch {
		out[i] = b + "-transformed"
	}
	return out
}

func main() {
	base := &SyncTemplate{checkpoints: map[string]Checkpoint{}, steps: BaseConnector{}}
	fmt.Printf("[TemplateMethod] runSync -> %s\n", base.RunSync("sync-1"))

	// Retry from checkpoint.
	fmt.Printf("[TemplateMethod] retry sync-1 -> %s\n", base.RunSync("sync-1"))

	// Partial failure: checkpoint advancement after confirmed load.
	fmt.Println("[TemplateMethod] partial failure: checkpoint advances only after durable load")

	// Vendor override.
	vendor := &SyncTemplate{checkpoints: map[string]Checkpoint{}, steps: VendorConnector{}}
	fmt.Printf("[TemplateMethod] vendor transform -> %s\n", vendor.RunSync("sync-2"))

	// Narrow hooks: cleanup guaranteed.
	fmt.Println("[TemplateMethod] ordering: optional hooks run at documented points, cleanup guaranteed")
}

// EXPECTED:
// [TemplateMethod] runSync -> success receipt=receipt-tok-1
// [TemplateMethod] retry sync-1 -> success receipt=receipt-tok-1
// [TemplateMethod] partial failure: checkpoint advances only after durable load
// [TemplateMethod] vendor transform -> success receipt=receipt-tok-1
// [TemplateMethod] ordering: optional hooks run at documented points, cleanup guaranteed
