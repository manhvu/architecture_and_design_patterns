// Adapter: InventoryAdapter converts reservation command to legacy SOAP client.
// Target = InventoryPort trait; Adaptee = LegacySoapClient; Adapter = InventoryAdapter.
trait InventoryPort {
    fn reserve(&self, command: &Reservation) -> ReservationResult;
}

#[derive(Clone)]
struct Reservation { key: String, lines: Vec<(u32, u32)> } // (lineId, qty)

#[derive(Debug)]
struct ReservationResult { accepted: Vec<u32>, rejected: Vec<u32>, key: String, pending: bool }

struct LegacyReply { outcome: &'static str, accepted: Vec<u32>, rejected: Vec<u32> }

struct LegacySoapClient;
impl LegacySoapClient {
    // Edge: status codes/line ids may arrive out of order.
    fn reserve_or_query(&self, corr: &str, lines: &[(u32,u32)]) -> LegacyReply {
        if corr == "unknown" {
            return LegacyReply { outcome: "UNKNOWN", accepted: vec![], rejected: vec![] };
        }
        // simulate partial: line 2 rejected
        let mut acc = Vec::new();
        let mut rej = Vec::new();
        for (id, _q) in lines {
            if *id == 2 { rej.push(*id); } else { acc.push(*id); }
        }
        // out-of-order shuffle: reverse
        acc.reverse();
        rej.reverse();
        LegacyReply { outcome: "OK", accepted: acc, rejected: rej }
    }
}

struct InventoryAdapter { client: LegacySoapClient }

impl InventoryPort for InventoryAdapter {
    fn reserve(&self, command: &Reservation) -> ReservationResult {
        let reply = self.client.reserve_or_query(&command.key, &command.lines);
        // Edge: UNKNOWN -> pending, not success/fail.
        if reply.outcome == "UNKNOWN" {
            return ReservationResult { accepted: vec![], rejected: vec![], key: command.key.clone(), pending: true };
        }
        // Edge: partial result preserved; matched by line id not position.
        ReservationResult {
            accepted: reply.accepted,
            rejected: reply.rejected,
            key: command.key.clone(),
            pending: false,
        }
    }
}

fn main() {
    let adapter = InventoryAdapter { client: LegacySoapClient };
    // success partial
    let cmd = Reservation { key: "res-1".into(), lines: vec![(1,5),(2,3),(3,1)] };
    let r = adapter.reserve(&cmd);
    println!("[Adapter] key={} accepted={:?} rejected={:?} pending={}", r.key, r.accepted, r.rejected, r.pending);
    // Edge: retry ambiguous -> pending
    let cmd2 = Reservation { key: "unknown".into(), lines: vec![(1,5)] };
    let r2 = adapter.reserve(&cmd2);
    println!("[Adapter] retry key={} pending={} (ambiguous preserved)", r2.key, r2.pending);
    // Edge: out-of-order matched by id already in vectors
    let cmd3 = Reservation { key: "res-2".into(), lines: vec![(4,1),(5,2)] };
    let r3 = adapter.reserve(&cmd3);
    println!("[Adapter] key={} accepted={:?} rejected={:?}", r3.key, r3.accepted, r3.rejected);
}

// EXPECTED:
// [Adapter] key=res-1 accepted=[3, 1] rejected=[2] pending=false
// [Adapter] retry key=unknown pending=true (ambiguous preserved)
// [Adapter] key=res-2 accepted=[5, 4] rejected=[]