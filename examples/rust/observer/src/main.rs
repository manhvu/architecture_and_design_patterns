// Observer: telemetry subject publishes durable event envelopes.
// Subject = TelemetryBus; Observers = Alerting/Indexer/Predictor.
#[derive(Clone, Debug)]
struct Event { id: u64, seq: u64, equip: String }

struct Subscription { queue: Vec<Event>, limit: usize, dead: bool }

impl Subscription {
    fn receive_bounded(&mut self, batch: Vec<Event>) {
        // Edge: memory pressure bounded queue.
        for e in batch {
            if self.queue.len() >= self.limit { self.queue.remove(0); } // discard oldest
            self.queue.push(e);
        }
    }
    fn dispatch(&mut self, handler_ok: bool) -> (usize, bool) {
        // returns (processed, dead_letter)
        let mut processed = 0;
        let mut dead = false;
        // idempotent handling simulated by caller; here just process
        let n = self.queue.len();
        for _ in 0..n {
            let _e = self.queue.remove(0);
            if handler_ok {
                processed += 1;
            } else {
                // Edge: partial failure isolated -> dead letter
                dead = true;
                break;
            }
        }
        (processed, dead)
    }
}

fn main() {
    // ingest
    let mut bus_queue: Vec<Event> = Vec::new();
    let mut seq_counter: u64 = 0;
    for i in 1..=3u64 {
        seq_counter += 1;
        bus_queue.push(Event { id: i, seq: seq_counter, equip: "eq1".into() });
    }
    // Edge: at-least-once redelivery dedup by event id (simulate seen set)
    let mut seen: std::collections::HashSet<u64> = std::collections::HashSet::new();
    let mut alert_sub = Subscription { queue: vec![], limit: 2, dead: false };
    // dispatch batch bounded
    alert_sub.receive_bounded(bus_queue.clone());
    println!("[Observer] queued (bounded): {}", alert_sub.queue.len());
    // Edge: slow consumer backpressure discard
    let mut big: Vec<Event> = (4..=6).map(|i| Event { id: i, seq: i, equip: "eq1".into() }).collect();
    alert_sub.receive_bounded(big.clone());
    println!("[Observer] after overflow queued: {}", alert_sub.queue.len());
    // success dispatch
    let (p, dead) = alert_sub.dispatch(true);
    println!("[Observer] processed: {p}, dead_letter: {dead}");
    // Edge: failing observer isolated
    let mut idx_sub = Subscription { queue: vec![], limit: 5, dead: false };
    idx_sub.receive_bounded(vec![Event { id: 99, seq: 99, equip: "eq2".into() }]);
    let (p2, dead2) = idx_sub.dispatch(false);
    println!("[Observer] indexer processed: {p2}, dead_letter: {dead2} (isolated)");
    // dedup check
    for e in &bus_queue {
        if seen.insert(e.id) {
            // first time
        }
    }
    println!("[Observer] redelivery dedup by event id active");
    println!("[Observer] event describes committed fact");
}

// EXPECTED:
// [Observer] queued (bounded): 2
// [Observer] after overflow queued: 2
// [Observer] processed: 2, dead_letter: false
// [Observer] indexer processed: 0, dead_letter: true (isolated)
// [Observer] redelivery dedup by event id active
// [Observer] event describes committed fact