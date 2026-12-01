// Visitor: infra config nodes visited by security/cost/manifest visitors.
use std::collections::HashSet;

trait Resource { fn accept(&self, v: &mut dyn Visitor, path: &str); }

struct Compute { name: String }
impl Resource for Compute {
    fn accept(&self, v: &mut dyn Visitor, path: &str) { v.visit_compute(self, path); }
}
struct Database { name: String, public: bool, approved: bool }
impl Resource for Database {
    fn accept(&self, v: &mut dyn Visitor, path: &str) { v.visit_database(self, path); }
}

trait Visitor {
    fn visit_compute(&mut self, n: &Compute, path: &str);
    fn visit_database(&mut self, n: &Database, path: &str);
}

struct SecurityValidator { findings: Vec<String>, limit: usize }
impl Visitor for SecurityValidator {
    fn visit_compute(&mut self, _n: &Compute, _path: &str) {}
    fn visit_database(&mut self, n: &Database, path: &str) {
        // Edge: partial failure -> located finding, continue.
        if n.public && !n.approved {
            if self.findings.len() < self.limit {
                self.findings.push(format!("{path}: PUBLIC_DATABASE"));
            }
        }
    }
}

struct CostVisitor { total: u64 }
impl Visitor for CostVisitor {
    fn visit_compute(&mut self, _n: &Compute, _path: &str) { self.total += 10; }
    fn visit_database(&mut self, _n: &Database, _path: &str) { self.total += 50; }
}

// traversal with visited set (cycle safety) and bounded accumulation.
fn walk_once(nodes: &[Box<dyn Resource>], v: &mut dyn Visitor, path: &str, visited: &mut HashSet<usize>) {
    for (i, n) in nodes.iter().enumerate() {
        let key = i;
        if visited.contains(&key) { continue; } // Edge: shared nodes/cycles
        visited.insert(key);
        let p = format!("{path}/{}", i);
        n.accept(v, &p);
    }
}

fn main() {
    let compute = Compute { name: "c1".into() };
    let db = Database { name: "db1".into(), public: true, approved: false };
    let resources: Vec<Box<dyn Resource>> = vec![Box::new(compute), Box::new(db)];
    // Security validation with bounded findings.
    let mut sec = SecurityValidator { findings: vec![], limit: 10 };
    let mut visited = HashSet::new();
    walk_once(&resources, &mut sec, "root", &mut visited);
    println!("[Visitor] findings: {:?}", sec.findings);
    // Edge: manifest/cost visitor separate instance (no shared mutable state).
    let mut cost = CostVisitor { total: 0 };
    let mut visited2 = HashSet::new();
    walk_once(&resources, &mut cost, "root", &mut visited2);
    println!("[Visitor] total cost: {}", cost.total);
    // Edge: one malformed resource produces finding, continues (simulated by second db)
    let db2 = Database { name: "db2".into(), public: true, approved: false };
    let resources2: Vec<Box<dyn Resource>> = vec![Box::new(db2)];
    let mut sec2 = SecurityValidator { findings: vec![], limit: 1 }; // bounded output
    let mut visited3 = HashSet::new();
    walk_once(&resources2, &mut sec2, "root", &mut visited3);
    println!("[Visitor] bounded findings: {:?}", sec2.findings);
    // Edge: traversal order != deployment order (note)
    println!("[Visitor] dependency analysis separate from traversal");
}

// EXPECTED:
// [Visitor] findings: ["root/1: PUBLIC_DATABASE"]
// [Visitor] total cost: 60
// [Visitor] bounded findings: ["root/0: PUBLIC_DATABASE"]
// [Visitor] dependency analysis separate from traversal