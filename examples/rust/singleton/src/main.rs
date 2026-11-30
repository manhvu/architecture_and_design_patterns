// Singleton: one AuditLog behind OnceLock + Mutex.
// Get Instance = audit_log(); The One Instance = static cell.
use std::sync::{Mutex, OnceLock};

struct AuditLog {
    writes: u32,
}

static CELL: OnceLock<Mutex<AuditLog>> = OnceLock::new();

fn audit_log() -> &'static Mutex<AuditLog> {
    CELL.get_or_init(|| Mutex::new(AuditLog { writes: 0 }))
}

fn main() {
    {
        let mut a = audit_log().lock().unwrap();
        a.writes += 1; // boot
    }
    {
        let mut b = audit_log().lock().unwrap();
        b.writes += 1; // ready
    }
    let same = std::ptr::eq(audit_log(), audit_log());
    let count = audit_log().lock().unwrap().writes;
    println!("[Singleton] same instance: {same} ({:p})", audit_log());
    println!("[Singleton] write count: {count}");
}
