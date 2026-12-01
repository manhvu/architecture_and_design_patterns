// Builder: PipelineBuilder collects intent, validates dependencies, freezes definition.
// Director optional; Builder = PipelineBuilder; Product = PipelineDefinition.
#[derive(Clone, Debug)]
struct Stage { name: &'static str, requires: Vec<&'static str> }

struct PipelineDefinition { stages: Vec<Stage> }

struct PipelineBuilder {
    stages: Vec<Stage>,
    isolated: bool, // isolated state per assembly (concurrency edge)
}

impl PipelineBuilder {
    fn new() -> Self { PipelineBuilder { stages: Vec::new(), isolated: true } }
    fn checkout(&mut self) { self.stages.push(Stage { name: "checkout", requires: vec![] }); }
    fn tests(&mut self) { self.stages.push(Stage { name: "tests", requires: vec!["checkout"] }); }
    fn deploy(&mut self) { self.stages.push(Stage { name: "deploy", requires: vec!["tests", "approval"] }); }
    fn approval(&mut self) { self.stages.push(Stage { name: "approval", requires: vec!["tests"] }); }
    fn build(&self) -> Result<PipelineDefinition, &'static str> {
        // Edge: ordering - deploy requires tests & approval even if added first.
        let names: Vec<&str> = self.stages.iter().map(|s| s.name).collect();
        for s in &self.stages {
            for r in &s.requires {
                if !names.contains(r) {
                    return Err("missing predecessor");
                }
            }
        }
        // required stages check
        for req in ["checkout", "tests"] {
            if !names.contains(&req) {
                return Err("missing required stage");
            }
        }
        // topological-ish: ensure deploy after approval by sorting? We'll just freeze insertion but validate.
        Ok(PipelineDefinition { stages: self.stages.clone() })
    }
}

fn main() {
    // Edge: ordering - deploy added before tests/approval but build rejects missing preds.
    let mut b = PipelineBuilder::new();
    b.deploy();
    match b.build() {
        Err(e) => println!("[Builder] build rejected: {e}"),
        Ok(_) => println!("[Builder] unexpected success"),
    }

    // success path with isolated state (concurrency edge: fresh builder per request).
    let mut b = PipelineBuilder::new();
    b.checkout();
    b.tests();
    b.approval();
    b.deploy();
    let def = b.build().unwrap();
    // Edge: partial failure -> artifact generation happens only after build, separate submit.
    println!("[Builder] built {} stages (no remote side effects)", def.stages.len());
    for s in &def.stages {
        println!("[Builder] stage: {} (requires {:?})", s.name, s.requires);
    }
    println!("[Builder] submit deferred to separate operation");
}

// EXPECTED:
// [Builder] build rejected: missing predecessor
// [Builder] built 4 stages (no remote side effects)
// [Builder] stage: checkout (requires [])
// [Builder] stage: tests (requires ["checkout"])
// [Builder] stage: approval (requires ["tests"])
// [Builder] stage: deploy (requires ["tests", "approval"])
// [Builder] submit deferred to separate operation