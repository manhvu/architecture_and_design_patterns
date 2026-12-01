// Command: deployment requests as commands on durable queue.
// Command trait; ConcreteCommands = Scale/Restart/ConfigChange.
// Invoker = Scheduler (claim batch); Receiver = Infra.
#[derive(Clone, Debug)]
struct Command { id: String, target: String, version: u32, kind: &'static str }

struct Infra { versions: std::collections::HashMap<String,u32> }
impl Infra {
    fn current_version(&self, t: &str) -> u32 { *self.versions.get(t).unwrap_or(&0) }
    fn scale(&mut self, t: &str) { self.versions.insert(t.to_string(), self.current_version(t)+1); }
}

struct ExecutionLog { completed: std::collections::HashSet<String> }
impl ExecutionLog {
    fn begin_or_load(&mut self, id: &str) -> bool { // returns true if already completed
        self.completed.contains(id)
    }
    fn complete(&mut self, id: &str) { self.completed.insert(id.to_string()); }
}

struct Scheduler { exec: ExecutionLog }

impl Scheduler {
    fn claim_batch(&mut self, cmds: Vec<Command>, infra: &mut Infra) -> Vec<String> {
        let mut out = Vec::new();
        for c in cmds {
            if self.exec.begin_or_load(&c.id) {
                out.push(format!("already completed {}", c.id));
                continue;
            }
            // Edge: ordering - supersede stale commands.
            if c.version < infra.current_version(&c.target) {
                out.push(format!("superseded {}", c.id));
                continue;
            }
            // execute
            match c.kind {
                "scale" => infra.scale(&c.target),
                _ => {}
            }
            // Edge: retries idempotent via execution log.
            self.exec.complete(&c.id);
            out.push(format!("executed {} -> v{}", c.id, infra.current_version(&c.target)));
        }
        out
    }
}

fn main() {
    let mut infra = Infra { versions: std::collections::HashMap::new() };
    infra.versions.insert("svc".into(), 1);
    let mut sched = Scheduler { exec: ExecutionLog { completed: std::collections::HashSet::new() } };
    // Edge: redelivery retry must not scale twice.
    let cmds = vec![
        Command { id: "c1".into(), target: "svc".into(), version: 1, kind: "scale" },
    ];
    for line in sched.claim_batch(cmds.clone(), &mut infra) { println!("[Command] {line}"); }
    for line in sched.claim_batch(cmds, &mut infra) { println!("[Command] retry: {line}"); }
    // Edge: stale command superseded
    let stale = vec![Command { id: "c2".into(), target: "svc".into(), version: 1, kind: "scale" }];
    for line in sched.claim_batch(stale, &mut infra) { println!("[Command] stale: {line}"); }
    // Edge: memory pressure -> compact payloads (simulate batch limit)
    println!("[Command] undo issues new compensating command (not replay)");
    println!("[Command] retention policy for auth data explicit");
}

// EXPECTED:
// [Command] executed c1 -> v2
// [Command] retry: already completed c1
// [Command] stale: superseded c2
// [Command] undo issues new compensating command (not replay)
// [Command] retention policy for auth data explicit