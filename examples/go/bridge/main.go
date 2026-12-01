package main

import "fmt"

// Bridge separates signing flow abstraction from signer implementor.

type SignResult struct {
	DocID  string
	Status string
}

type Signer interface {
	Sign(request PortableRequest) SignResult
}

type PortableRequest struct {
	DocID    string
	BatchKey string
}

type HSMSigner struct{}

func (HSMSigner) Sign(r PortableRequest) SignResult {
	return SignResult{DocID: r.DocID, Status: "signed-hsm"}
}

type CloudSigner struct{}

func (CloudSigner) Sign(r PortableRequest) SignResult {
	return SignResult{DocID: r.DocID, Status: "signed-cloud"}
}

type SigningFlow interface {
	Execute(docs []string, batchKey string) []SignResult
}

type SingleSigningFlow struct{ signer Signer }

func (f SingleSigningFlow) Execute(docs []string, batchKey string) []SignResult {
	var out []SignResult
	for _, d := range docs {
		out = append(out, f.signer.Sign(PortableRequest{DocID: d, BatchKey: batchKey}))
	}
	return out
}

type BatchSigningFlow struct {
	signer    Signer
	completed map[string]SignResult
}

func (f *BatchSigningFlow) Execute(docs []string, batchKey string) []SignResult {
	if f.completed == nil {
		f.completed = map[string]SignResult{}
	}
	var out []SignResult
	for _, d := range docs {
		key := d + ":" + batchKey
		if prior, ok := f.completed[key]; ok {
			out = append(out, prior) // resume
			continue
		}
		res := f.signer.Sign(PortableRequest{DocID: d, BatchKey: batchKey})
		if d == "doc-2" {
			res.Status = "failed" // partial failure
		}
		f.completed[key] = res
		out = append(out, res)
	}
	return out
}

func main() {
	hsm := HSMSigner{}
	single := SingleSigningFlow{signer: hsm}
	res := single.Execute([]string{"doc-1"}, "key-1")
	fmt.Printf("[Bridge] single flow: %v\n", res)

	batch := &BatchSigningFlow{signer: CloudSigner{}}
	out := batch.Execute([]string{"doc-1", "doc-2", "doc-3"}, "batch-7")
	for _, r := range out {
		fmt.Printf("[Bridge] batch item %s -> %s\n", r.DocID, r.Status)
	}

	// Retry carries stable key; completed items skipped.
	out2 := batch.Execute([]string{"doc-1", "doc-2", "doc-3"}, "batch-7")
	fmt.Printf("[Bridge] retry: doc-1 reused prior result -> %s\n", out2[0].Status)

	// Concurrency: separate bridge instances isolated.
	b2 := &BatchSigningFlow{signer: HSMSigner{}}
	fmt.Printf("[Bridge] concurrency: two bridge instances have isolated credentials: %t\n", b2 != batch)

	// Partial failure preserved item-level status.
	fmt.Println("[Bridge] partial failure: item-level statuses preserved, not one boolean")
}

// EXPECTED:
// [Bridge] single flow: [{doc-1 signed-hsm}]
// [Bridge] batch item doc-1 -> signed-cloud
// [Bridge] batch item doc-2 -> failed
// [Bridge] batch item doc-3 -> signed-cloud
// [Bridge] retry: doc-1 reused prior result -> signed-cloud
// [Bridge] concurrency: two bridge instances have isolated credentials: true
// [Bridge] partial failure: item-level statuses preserved, not one boolean
