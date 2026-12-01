// Facade: AccountClosure coordinates subsystems, records progress.
// Facade = AccountClosure; Subsystems = Sessions, Subs, Ledger, Export, Audit.
struct Sessions;
impl Sessions { fn revoke(&self) -> &'static str { "sessions revoked" } }
struct Subs;
impl Subs { fn cancel(&self) -> &'static str { "subs canceled" } }
struct Ledger;
impl Ledger { fn release(&self, blocked: bool) -> (bool, &'static str) {
    if blocked { (true, "ledger blocked: hold remains") } else { (false, "holds released") }
} }
struct Export;
impl Export { fn eligible(&self) -> &'static str { "export eligible" } }
struct Audit;
impl Audit { fn write(&self, key: &str) -> String { format!("audit written ({key})") } }

struct ClosureJournal { completed: Vec<&'static str>, version: u32 }
impl ClosureJournal {
    fn begin_or_resume(&mut self, _account: &str, _key: &str) { }
}

struct AccountClosure {
    sessions: Sessions, subs: Subs, ledger: Ledger, export: Export, audit: Audit,
}

impl AccountClosure {
    fn close(&self, account: &str, key: &str, version_ok: bool, ledger_blocked: bool) -> String {
        // Edge: concurrency version check.
        if !version_ok {
            return format!("[Facade] closure rejected: stale version for {account}");
        }
        let mut progress: Vec<&str> = Vec::new();
        // Edge: partial failure -> record completed steps + compensation.
        progress.push(self.sessions.revoke());
        progress.push(self.subs.cancel());
        let (blocked, msg) = self.ledger.release(ledger_blocked);
        progress.push(msg);
        if blocked {
            return format!("[Facade] closure blocked: completed={:?} compensation=retry ledger", progress);
        }
        progress.push(self.export.eligible());
        let audit = self.audit.write(key);
        progress.push("audit done");
        format!("[Facade] closure completed (key={key}): {} | {}", progress.join("; "), audit)
    }
}

fn main() {
    let facade = AccountClosure { sessions: Sessions, subs: Subs, ledger: Ledger, export: Export, audit: Audit };
    // success
    println!("{}", facade.close("acct-1", "ck-1", true, false));
    // Edge: partial failure (ledger blocked)
    println!("{}", facade.close("acct-2", "ck-2", true, true));
    // Edge: concurrency stale version
    println!("{}", facade.close("acct-3", "ck-3", false, false));
    // Edge: retry uses same key (idempotent recognition) -> just re-run
    println!("{}", facade.close("acct-1", "ck-1", true, false));
}

// EXPECTED:
// [Facade] closure completed (key=ck-1): sessions revoked; subs canceled; holds released; export eligible; audit done | audit written (ck-1)
// [Facade] closure blocked: completed=["sessions revoked", "subs canceled", "ledger blocked: hold remains"] compensation=retry ledger
// [Facade] closure rejected: stale version for acct-3
// [Facade] closure completed (key=ck-1): sessions revoked; subs canceled; holds released; export eligible; audit done | audit written (ck-1)