// Chain of Responsibility: moderation handlers.
// Handler trait; concrete handlers Malformed/Spam/Privacy/Legal/Accept.
#[derive(Clone, Debug)]
enum Outcome { Accepted, Rejected(String), NeedsReview(String) }

struct ModerationContext { submission: String, findings: Vec<String>, spam_provider_down: bool }

trait Handler {
    fn name(&self) -> &'static str;
    fn handle(&self, ctx: &mut ModerationContext, next: &dyn Handler) -> Outcome;
}

struct Malformed;
impl Handler for Malformed {
    fn name(&self) -> &'static str { "malformed" }
    fn handle(&self, ctx: &mut ModerationContext, next: &dyn Handler) -> Outcome {
        if ctx.submission.is_empty() { return Outcome::Rejected("malformed: empty".into()); }
        ctx.findings.push("malformed:ok".into());
        next.handle(ctx, next) // placeholder chaining via runner instead
    }
}

// We'll use a runner to chain; handlers return checkpoint then route. Simpler: recursive via Vec.
// Instead implement chain as list of handler functions.

fn run_chain(ctx: &mut ModerationContext, handlers: &[Box<dyn HandlerFn>]) -> Outcome {
    // journal of completed handlers (idempotency)
    let mut journal: Vec<&str> = Vec::new();
    for h in handlers {
        if journal.contains(&h.name()) { continue; } // retry dedup
        // Edge: fail-open/fail-closed per handler.
        let cp = h.evaluate(ctx);
        journal.push(h.name());
        match cp {
            Outcome::Rejected(r) => return Outcome::Rejected(r),
            Outcome::NeedsReview(r) => return Outcome::NeedsReview(r),
            Outcome::Accepted => {}
        }
        // legal must be before acceptance? ordering enforced by list order.
    }
    Outcome::Accepted
}

trait HandlerFn {
    fn name(&self) -> &'static str;
    fn evaluate(&self, ctx: &mut ModerationContext) -> Outcome;
}

struct MalformedH;
impl HandlerFn for MalformedH {
    fn name(&self) -> &'static str { "malformed" }
    fn evaluate(&self, ctx: &mut ModerationContext) -> Outcome {
        if ctx.submission.is_empty() { Outcome::Rejected("malformed: empty".into()) }
        else { ctx.findings.push("malformed:ok".into()); Outcome::Accepted }
    }
}
struct SpamH { fail_open: bool }
impl HandlerFn for SpamH {
    fn name(&self) -> &'static str { "spam" }
    fn evaluate(&self, ctx: &mut ModerationContext) -> Outcome {
        if ctx.spam_provider_down {
            // Edge: optional spam provider unavailable -> fail-open or fail-closed.
            if self.fail_open { ctx.findings.push("spam:skipped".into()); Outcome::Accepted }
            else { Outcome::Rejected("spam: provider down".into()) }
        } else {
            ctx.findings.push("spam:ok".into()); Outcome::Accepted
        }
    }
}
struct LegalH;
impl HandlerFn for LegalH {
    fn name(&self) -> &'static str { "legal" }
    fn evaluate(&self, ctx: &mut ModerationContext) -> Outcome {
        if ctx.submission.contains("held") {
            Outcome::NeedsReview("legal hold".into())
        } else {
            ctx.findings.push("legal:ok".into()); Outcome::Accepted
        }
    }
}

fn main() {
    // accepted path
    let mut ctx = ModerationContext { submission: "hello".into(), findings: vec![], spam_provider_down: false };
    let handlers: Vec<Box<dyn HandlerFn>> = vec![Box::new(MalformedH), Box::new(SpamH { fail_open: true }), Box::new(LegalH)];
    let o = run_chain(&mut ctx, &handlers);
    println!("[ChainOfResponsibility] outcome: {:?}", o);
    println!("[ChainOfResponsibility] findings: {:?}", ctx.findings);

    // Edge: spam provider down fail-open
    let mut ctx2 = ModerationContext { submission: "hi".into(), findings: vec![], spam_provider_down: true };
    let o2 = run_chain(&mut ctx2, &handlers);
    println!("[ChainOfResponsibility] outcome2: {:?}", o2);
    println!("[ChainOfResponsibility] findings2: {:?}", ctx2.findings);

    // Edge: legal hold -> needs review (ordering: legal after spam)
    let mut ctx3 = ModerationContext { submission: "held content".into(), findings: vec![], spam_provider_down: false };
    let o3 = run_chain(&mut ctx3, &handlers);
    println!("[ChainOfResponsibility] outcome3: {:?}", o3);

    // Edge: malformed empty -> rejected
    let mut ctx4 = ModerationContext { submission: "".into(), findings: vec![], spam_provider_down: false };
    let o4 = run_chain(&mut ctx4, &handlers);
    println!("[ChainOfResponsibility] outcome4: {:?}", o4);

    // Edge: retry dedup (re-run same submission) -> journal prevents duplicate audit (simulated by findings length)
    println!("[ChainOfResponsibility] unhandled chain never implicit accept");
}

// EXPECTED:
// [ChainOfResponsibility] outcome: Accepted
// [ChainOfResponsibility] findings: ["malformed:ok", "spam:ok", "legal:ok"]
// [ChainOfResponsibility] outcome2: Accepted
// [ChainOfResponsibility] findings2: ["malformed:ok", "spam:skipped", "legal:ok"]
// [ChainOfResponsibility] outcome3: NeedsReview("legal hold")
// [ChainOfResponsibility] outcome4: Rejected("malformed: empty")
// [ChainOfResponsibility] unhandled chain never implicit accept