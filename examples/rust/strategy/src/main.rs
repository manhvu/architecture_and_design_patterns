// Strategy: rate limit algorithms behind LimitAlgorithm trait.
use std::collections::HashMap;

trait LimitAlgorithm {
    fn name(&self) -> &'static str;
    fn consume(&self, state: &mut i64, cost: i64, now: u64, window: u64) -> (bool, u64); // (allowed, retry_after)
}

struct FixedWindow;
impl LimitAlgorithm for FixedWindow {
    fn name(&self) -> &'static str { "fixed-window" }
    fn consume(&self, state: &mut i64, cost: i64, now: u64, window: u64) -> (bool, u64) {
        // state = count in current window; reset if window passed (window id stored separately not here; simplified)
        if *state + cost <= 5 { *state += cost; (true, 0) } else { (false, window - (now % window)) }
    }
}

struct TokenBucket;
impl LimitAlgorithm for TokenBucket {
    fn name(&self) -> &'static str { "token-bucket" }
    fn consume(&self, state: &mut i64, cost: i64, _now: u64, _window: u64) -> (bool, u64) {
        if *state >= cost { *state -= cost; (true, 0) } else { (false, 1) }
    }
}

struct LimiterContext {
    states: HashMap<String, i64>,
    fail_open: bool,
}

impl LimiterContext {
    fn check<A: LimitAlgorithm>(&mut self, algo: &A, key: &str, cost: i64, now: u64) -> String {
        // Edge: state store unavailable -> degraded policy.
        // Simulate store unavailable for key "down".
        if key == "down" {
            if self.fail_open { return format!("[Strategy] {} degraded (fail-open)", algo.name()); }
            else { return format!("[Strategy] {} degraded (fail-closed)", algo.name()); }
        }
        let st = self.states.entry(key.to_string()).or_insert_with(|| if algo.name().contains("token") { 5 } else { 0 });
        let (allowed, retry) = algo.consume(st, cost, now, 10);
        format!("[Strategy] {} key={} allowed={} retry_after={} algo={}", algo.name(), key, allowed, retry, algo.name())
    }
}

fn main() {
    let mut ctx = LimiterContext { states: HashMap::new(), fail_open: true };
    // fixed window allow then throttle
    let fw = FixedWindow;
    println!("{}", ctx.check(&fw, "u1", 3, 1));
    println!("{}", ctx.check(&fw, "u1", 3, 1)); // exceeds 5
    // token bucket
    let tb = TokenBucket;
    println!("{}", ctx.check(&tb, "u2", 2, 1));
    println!("{}", ctx.check(&tb, "u2", 4, 1)); // exceeds
    // Edge: degraded fail-open
    println!("{}", ctx.check(&fw, "down", 1, 1));
    // Edge: high-cardinality expiry (bounded cache) note
    println!("[Strategy] bounded local cache & expiry required");
    // Edge: client retry consumes budget (second identical request)
    println!("{}", ctx.check(&fw, "u1", 1, 2));
}

// EXPECTED:
// [Strategy] fixed-window key=u1 allowed=true retry_after=0 algo=fixed-window
// [Strategy] fixed-window key=u1 allowed=false retry_after=9 algo=fixed-window
// [Strategy] token-bucket key=u2 allowed=true retry_after=0 algo=token-bucket
// [Strategy] token-bucket key=u2 allowed=false retry_after=1 algo=token-bucket
// [Strategy] fixed-window degraded (fail-open)
// [Strategy] bounded local cache & expiry required
// [Strategy] fixed-window key=u1 allowed=true retry_after=0 algo=fixed-window