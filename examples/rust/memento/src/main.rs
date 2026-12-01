// Memento: graph editor snapshots with version check + validation into temp.
#[derive(Clone, Debug)]
struct Graph { nodes: Vec<String>, edges: Vec<(usize,usize)> }

#[derive(Clone, Debug)]
struct Memento { schema: u32, base_version: u32, state: Graph }

struct GraphEditor { graph: Graph, version: u32 }
impl GraphEditor {
    fn capture(&self) -> Memento {
        Memento { schema: 1, base_version: self.version, state: self.graph.clone() }
    }
    fn from_validated_snapshot(s: &Memento) -> Result<Graph, &'static str> {
        if s.schema != 1 { return Err("schema mismatch"); }
        // Edge: partial failure -> validate complete before swap.
        if s.state.nodes.is_empty() { return Err("empty graph"); }
        Ok(s.state.clone())
    }
    fn restore(&mut self, snap: &Memento, current_saved_version: u32) -> String {
        // Edge: concurrency version check.
        if snap.base_version != current_saved_version {
            return "[Memento] conflict: requires merge".to_string();
        }
        match Self::from_validated_snapshot(snap) {
            Err(e) => format!("[Memento] restore failed: {e} (model unchanged)"),
            Ok(candidate) => {
                self.graph = candidate;
                self.version += 1;
                "[Memento] restored draft (no infra deployment)".to_string()
            }
        }
    }
}

struct History { stack: Vec<Memento>, limit: usize }
impl History {
    fn push(&mut self, m: Memento) {
        // Edge: memory pressure -> bounded stack.
        if self.stack.len() >= self.limit { self.stack.remove(0); }
        self.stack.push(m);
    }
}

fn main() {
    let mut ed = GraphEditor { graph: Graph { nodes: vec!["a".into()], edges: vec![] }, version: 1 };
    let m1 = ed.capture();
    // mutate
    ed.graph.nodes.push("b".into());
    ed.version = 2;
    // Edge: memory pressure bounded history
    let mut hist = History { stack: vec![], limit: 2 };
    hist.push(m1.clone());
    hist.push(ed.capture());
    hist.push(ed.capture()); // evicts oldest
    println!("[Memento] history size bounded: {}", hist.stack.len());
    // Edge: restore old memento conflicts (version mismatch)
    let old = m1.clone();
    println!("{}", ed.restore(&old, 2)); // base_version 1 != 2 -> conflict
    // success restore with matching version
    let cur = ed.capture();
    println!("{}", ed.restore(&cur, ed.version)); // base_version current -> ok? base_version == current_saved_version? cur.base_version=ed.version before restore (2). current_saved_version passed 2. ok
    // Edge: partial failure invalid snapshot
    let bad = Memento { schema: 1, base_version: ed.version, state: Graph { nodes: vec![], edges: vec![] } };
    println!("{}", ed.restore(&bad, ed.version));
    println!("[Memento] undo changes editor model only");
}

// EXPECTED:
// [Memento] history size bounded: 2
// [Memento] conflict: requires merge
// [Memento] restored draft (no infra deployment)
// [Memento] restore failed: empty graph (model unchanged)
// [Memento] undo changes editor model only