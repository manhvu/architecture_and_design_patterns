// Terminal expressions: Number, Variable. Nonterminal: Add.
// Context = map holding x = 4.
use std::collections::HashMap;

type Context = HashMap<String, i32>;

trait Expr {
    fn eval(&self, ctx: &Context) -> i32;
}

struct Number(i32);
impl Expr for Number {
    fn eval(&self, _ctx: &Context) -> i32 {
        self.0
    }
}

struct Variable(String);
impl Expr for Variable {
    fn eval(&self, ctx: &Context) -> i32 {
        ctx[&self.0]
    }
}

struct Add {
    left: Box<dyn Expr>,
    right: Box<dyn Expr>,
}
impl Expr for Add {
    fn eval(&self, ctx: &Context) -> i32 {
        self.left.eval(ctx) + self.right.eval(ctx)
    }
}

fn main() {
    let mut ctx = Context::new();
    ctx.insert("x".to_string(), 4);
    let expr = Add {
        left: Box::new(Number(3)),
        right: Box::new(Variable("x".to_string())),
    };
    println!("[Interpreter] 3 + x = {}", expr.eval(&ctx));
}
