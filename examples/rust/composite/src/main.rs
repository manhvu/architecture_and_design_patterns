// Composite: pipeline stages/groups. Component = PipelineComponent trait.
// Leaf = JobLeaf; Composite = SequentialGroup/ParallelGroup.
trait PipelineComponent {
    fn run(&self, ctx: &mut RunCtx) -> Outcome;
    fn summarize(&self, visited: &mut std::collections::HashSet<usize>) -> String;
}

#[derive(Clone, Debug)]
enum Outcome { Success, Failed, Canceled }

#[derive(Default)]
struct RunCtx { cancelled: bool, outcomes: Vec<(String, Outcome)> }

struct JobLeaf { name: &'static str, fail: bool }
impl PipelineComponent for JobLeaf {
    fn run(&self, ctx: &mut RunCtx) -> Outcome {
        if ctx.cancelled { return Outcome::Canceled; }
        let o = if self.fail { Outcome::Failed } else { Outcome::Success };
        ctx.outcomes.push((self.name.to_string(), o.clone()));
        o
    }
    fn summarize(&self, _v: &mut std::collections::HashSet<usize>) -> String {
        format!("job:{}", self.name)
    }
}

struct SequentialGroup { name: &'static str, children: Vec<Box<dyn PipelineComponent>>, stop_on_fail: bool }
impl PipelineComponent for SequentialGroup {
    fn run(&self, ctx: &mut RunCtx) -> Outcome {
        for c in &self.children {
            let o = c.run(ctx);
            // Edge: ordering policy - stop or continue after failure.
            if let Outcome::Failed = o {
                if self.stop_on_fail {
                    ctx.outcomes.push((self.name.to_string(), Outcome::Failed));
                    return Outcome::Failed;
                }
            }
            if ctx.cancelled { return Outcome::Canceled; }
        }
        Outcome::Success
    }
    fn summarize(&self, visited: &mut std::collections::HashSet<usize>) -> String {
        let key = self as *const _ as usize;
        if visited.contains(&key) { return format!("group:{}(cycle)", self.name); }
        visited.insert(key);
        let parts: Vec<String> = self.children.iter().map(|c| c.summarize(visited)).collect();
        format!("group:{}[{}]", self.name, parts.join(","))
    }
}

struct ParallelGroup { name: &'static str, children: Vec<Box<dyn PipelineComponent>>, fanout: usize }
impl PipelineComponent for ParallelGroup {
    fn run(&self, ctx: &mut RunCtx) -> Outcome {
        // Edge: bounded fan-out + cancellation reaches descendants.
        let mut count = 0;
        for c in &self.children {
            if count >= self.fanout {
                ctx.outcomes.push(("skipped".into(), Outcome::Canceled));
                continue;
            }
            let o = c.run(ctx);
            if let Outcome::Failed = o {
                ctx.cancelled = true; // cancel remaining
            }
            count += 1;
        }
        // Edge: partial failure preserved per child.
        Outcome::Success
    }
    fn summarize(&self, visited: &mut std::collections::HashSet<usize>) -> String {
        let key = self as *const _ as usize;
        if visited.contains(&key) { return format!("group:{}(cycle)", self.name); }
        visited.insert(key);
        let parts: Vec<String> = self.children.iter().map(|c| c.summarize(visited)).collect();
        format!("group:{}[{}]", self.name, parts.join(","))
    }
}

fn main() {
    // sequential stops on fail
    let seq = SequentialGroup {
        name: "seq",
        children: vec![Box::new(JobLeaf { name: "a", fail: false }), Box::new(JobLeaf { name: "b", fail: true }), Box::new(JobLeaf { name: "c", fail: false })],
        stop_on_fail: true,
    };
    let mut ctx = RunCtx::default();
    let o = seq.run(&mut ctx);
    println!("[Composite] sequential outcome: {:?}", o);
    println!("[Composite] outcomes: {:?}", ctx.outcomes);

    // parallel partial failure
    let par = ParallelGroup {
        name: "par",
        children: vec![Box::new(JobLeaf { name: "x", fail: false }), Box::new(JobLeaf { name: "y", fail: true }), Box::new(JobLeaf { name: "z", fail: false })],
        fanout: 2,
    };
    let mut ctx2 = RunCtx::default();
    let o2 = par.run(&mut ctx2);
    println!("[Composite] parallel outcome: {:?}", o2);
    println!("[Composite] outcomes: {:?}", ctx2.outcomes);

    // summarize with visited (cycle safety)
    let leaf = JobLeaf { name: "leaf", fail: false };
    let mut v = std::collections::HashSet::new();
    println!("[Composite] summary: {}", leaf.summarize(&mut v));
}

// EXPECTED:
// [Composite] sequential outcome: Failed
// [Composite] outcomes: [("a", Success), ("b", Failed), ("seq", Failed)]
// [Composite] parallel outcome: Success
// [Composite] outcomes: [("x", Success), ("y", Failed), ("skipped", Canceled)]
// [Composite] summary: job:leaf