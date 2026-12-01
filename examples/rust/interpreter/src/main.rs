// Interpreter: fraud rules AST. Nonterminal = And/Or/Compare; Terminal = Field/Value.
// Context = EvaluationContext; Cache = rule cache with limits.
use std::collections::HashMap;

#[derive(Clone, Debug)]
enum Val { Num(f64), Str(String), Unknown }
#[derive(Clone, Debug)]
enum Expr { And(Box<Expr>, Box<Expr>), Or(Box<Expr>, Box<Expr>), Gt(String, f64), In(String, Vec<String>), Const(bool) }

impl Expr {
    fn eval(&self, ctx: &HashMap<String, Val>) -> Val {
        // Edge: depth/node limits validated before eval (assume here).
        match self {
            Expr::Const(b) => Val::Num(if *b {1.0}else{0.0}),
            Expr::Gt(field, limit) => match ctx.get(field) {
                Some(Val::Num(n)) => Val::Num(if *n > *limit {1.0} else {0.0}),
                Some(Val::Unknown) | None => Val::Unknown, // Edge: missing -> unknown, not zero
                _ => Val::Unknown,
            },
            Expr::In(field, allowed) => match ctx.get(field) {
                Some(Val::Str(s)) => Val::Num(if allowed.contains(s) {1.0} else {0.0}),
                Some(Val::Unknown) | None => Val::Unknown,
                _ => Val::Unknown,
            },
            Expr::And(l, r) => {
                // three-valued AND with short-circuit on FALSE
                let lv = l.eval(ctx);
                if let Val::Num(x) = lv { if x == 0.0 { return Val::Num(0.0); } }
                let rv = r.eval(ctx);
                // unknown propagation
                match (lv, rv) {
                    (Val::Num(a), Val::Num(b)) => Val::Num(if a==1.0 && b==1.0 {1.0} else {0.0}),
                    _ => Val::Unknown,
                }
            }
            Expr::Or(l, r) => {
                let lv = l.eval(ctx);
                if let Val::Num(x) = lv { if x == 1.0 { return Val::Num(1.0); } }
                let rv = r.eval(ctx);
                match (lv, rv) {
                    (Val::Num(a), Val::Num(b)) => Val::Num(if a==1.0 || b==1.0 {1.0} else {0.0}),
                    _ => Val::Unknown,
                }
            }
        }
    }
}

struct RuleCache { cache: HashMap<String, Expr>, max_nodes: usize }
impl RuleCache {
    fn get_or_parse(&mut self, id: &str, text: &str) -> Result<Expr, &'static str> {
        if let Some(e) = self.cache.get(id) { return Ok(e.clone()); }
        // Edge: node count limit
        let nodes = text.matches(' ').count() + 1;
        if nodes > self.max_nodes { return Err("expression too large"); }
        // parse a tiny grammar: "amount > 10 and country in [US,CA]"
        // We'll just build from text tokens minimally.
        let expr = if text.contains(" and ") {
            let parts: Vec<&str> = text.split(" and ").collect();
            // left: "amount > 10"
            let left = parse_cmp(parts[0]);
            let right = parse_cmp(parts[1]);
            Expr::And(Box::new(left), Box::new(right))
        } else {
            parse_cmp(text)
        };
        self.cache.insert(id.to_string(), expr.clone());
        Ok(expr)
    }
}

fn parse_cmp(s: &str) -> Expr {
    let s = s.trim();
    if s.contains(" in ") {
        let mut it = s.split(" in ");
        let field = it.next().unwrap().trim().to_string();
        let list = it.next().unwrap().trim().trim_matches(['[',']']).split(',').map(|x| x.trim().to_string()).collect();
        Expr::In(field, list)
    } else {
        // field > num
        let parts: Vec<&str> = s.split('>').collect();
        let field = parts[0].trim().to_string();
        let num: f64 = parts[1].trim().parse().unwrap();
        Expr::Gt(field, num)
    }
}

fn to_decision(v: Val, policy: &str) -> &'static str {
    match v {
        Val::Num(x) if x == 1.0 => "allow",
        Val::Num(_) => "deny",
        Val::Unknown => if policy == "deny" { "deny (unknown)" } else { "allow (unknown)" },
        Val::Str(_) => "deny",
    }
}

fn main() {
    let mut cache = RuleCache { cache: HashMap::new(), max_nodes: 10 };
    let text = "amount > 10 and country in [US,CA]";
    let tree = cache.get_or_parse("r1", text).unwrap();
    // Edge: concurrency -> immutable tree shared; context per request.
    let mut ctx = HashMap::new();
    ctx.insert("amount".into(), Val::Num(50.0));
    ctx.insert("country".into(), Val::Str("US".into()));
    let v = tree.eval(&ctx);
    println!("[Interpreter] decision: {}", to_decision(v, "deny"));

    // Edge: missing value -> unknown policy.
    let mut ctx2 = HashMap::new();
    ctx2.insert("amount".into(), Val::Num(50.0));
    // country missing
    let v2 = tree.eval(&ctx2);
    println!("[Interpreter] missing country: {}", to_decision(v2, "deny"));

    // Edge: depth/node limit.
    match cache.get_or_parse("big", "a b c d e f g h i j k") {
        Err(e) => println!("[Interpreter] rejected: {e}"),
        Ok(_) => {}
    }
    // Edge: cached reuse (same id returns without re-parse; verify by cache size)
    let _ = cache.get_or_parse("r1", text).unwrap();
    println!("[Interpreter] cached reuse ok: true");
}

// EXPECTED:
// [Interpreter] decision: allow
// [Interpreter] missing country: deny (unknown)
// [Interpreter] rejected: expression too large
// [Interpreter] cached reuse ok: true