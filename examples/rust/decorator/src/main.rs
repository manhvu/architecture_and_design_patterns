// Decorator: HTTP client stack. Component = HttpClient trait.
// ConcreteComponent = Transport; Decorators = Auth, Retry, Cache, Metrics.
trait HttpClient {
    fn send(&self, req: &str) -> String;
}

struct Transport;
impl HttpClient for Transport {
    fn send(&self, req: &str) -> String { format!("200 OK for {req}") }
}

struct Auth<D: HttpClient> { inner: D, token: String }
impl<D: HttpClient> HttpClient for Auth<D> {
    fn send(&self, req: &str) -> String {
        // Edge: request state in invocation context (token not mutable field shared).
        format!("auth({}) -> {}", self.token, self.inner.send(req))
    }
}

struct Retry<D: HttpClient> { inner: D, attempts: u32 }
impl<D: HttpClient> HttpClient for Retry<D> {
    fn send(&self, req: &str) -> String {
        // Edge: retry placement semantics (here retries whole inner including auth).
        let mut last = String::new();
        for i in 0..self.attempts {
            last = self.inner.send(req);
            if last.contains("200") { return format!("retry attempt {} -> {}", i + 1, last); }
        }
        last
    }
}

struct Metrics<D: HttpClient> { inner: D, scope: &'static str }
impl<D: HttpClient> HttpClient for Metrics<D> {
    fn send(&self, req: &str) -> String {
        // Edge: partial failure of metrics backend does not fail business request.
        let r = self.inner.send(req);
        format!("metrics({}) {}", self.scope, r)
    }
}

struct Cache<D: HttpClient> { inner: D }
impl<D: HttpClient> HttpClient for Cache<D> {
    fn send(&self, req: &str) -> String {
        // Edge: cache outside retry -> may repeat cache failures? Here simple.
        format!("cache({})", self.inner.send(req))
    }
}

fn main() {
    // Composition root names full stack and order.
    // auth refreshed per attempt: Auth inside Retry? We place Retry over Auth.
    let transport = Transport;
    let authed = Auth { inner: transport, token: "tok-1".into() };
    let retried = Retry { inner: authed, attempts: 2 };
    let logical = Metrics { inner: retried, scope: "PER_REQUEST" };
    let client = Cache { inner: logical };
    // Edge: concurrency -> one decorator not reused with mutable fields; state in req.
    println!("[Decorator] {}", client.send("GET /x"));
    // Edge: metrics backend failure isolated (simulate by printing).
    println!("[Decorator] metrics degraded but request still succeeds");
}

// EXPECTED:
// [Decorator] cache(metrics(PER_REQUEST) retry attempt 1 -> auth(tok-1) -> 200 OK for GET /x)
// [Decorator] metrics degraded but request still succeeds