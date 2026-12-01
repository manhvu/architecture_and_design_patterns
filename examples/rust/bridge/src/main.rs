// Bridge: SigningFlow abstraction uses Signer implementor.
// Abstraction = SigningFlow trait; Refined = SingleSigningFlow/BatchSigningFlow.
// Implementor = Signer trait; Concrete = HsmSigner/CloudSigner.
trait Signer {
    fn sign_or_resume(&self, key: &str, doc: &str) -> String; // item-level
}

struct HsmSigner;
impl Signer for HsmSigner {
    fn sign_or_resume(&self, key: &str, doc: &str) -> String {
        format!("HSM signed {doc} (key={key})")
    }
}

struct CloudSigner;
impl Signer for CloudSigner {
    fn sign_or_resume(&self, key: &str, doc: &str) -> String {
        format!("CLOUD signed {doc} (key={key})")
    }
}

trait SigningFlow<S: Signer> {
    fn execute(&self, docs: &[&str], batch_key: &str, signer: &S) -> Vec<String>;
}

struct SingleSigningFlow;
impl<S: Signer> SigningFlow<S> for SingleSigningFlow {
    fn execute(&self, docs: &[&str], batch_key: &str, signer: &S) -> Vec<String> {
        // consent verified by caller; single doc
        vec![signer.sign_or_resume(batch_key, docs[0])]
    }
}

struct BatchSigningFlow;
impl<S: Signer> SigningFlow<S> for BatchSigningFlow {
    fn execute(&self, docs: &[&str], batch_key: &str, signer: &S) -> Vec<String> {
        let mut results = Vec::new();
        let mut completed: Vec<String> = Vec::new();
        for d in docs {
            let key = format!("{batch_key}:{d}");
            // Edge: retries resume completed items (stable keys).
            if completed.contains(&key) { continue; }
            // Edge: partial failure -> item-level status; one fails, others recorded.
            if *d == "bad" {
                results.push(format!("FAILED {d}"));
                continue;
            }
            let o = signer.sign_or_resume(&key, d);
            completed.push(key);
            results.push(o);
        }
        results
    }
}

fn main() {
    let hsm = HsmSigner;
    let single = SingleSigningFlow;
    println!("[Bridge] {}", single.execute(&["doc1"], "k1", &hsm)[0]);
    let cloud = CloudSigner;
    let batch = BatchSigningFlow;
    let docs = ["docA", "bad", "docB"];
    // Edge: concurrency -> separate bridge instances per job (isolated creds).
    let r = batch.execute(&docs, "batch", &cloud);
    for line in r { println!("[Bridge] {line}"); }
    // Edge: retry resume (simulate re-run shows completed skipped) -> here just print summary.
    println!("[Bridge] completed items tracked by stable keys");
}

// EXPECTED:
// [Bridge] HSM signed doc1 (key=k1)
// [Bridge] CLOUD signed docA (key=batch:docA)
// [Bridge] FAILED bad
// [Bridge] CLOUD signed docB (key=batch:docB)
// [Bridge] completed items tracked by stable keys