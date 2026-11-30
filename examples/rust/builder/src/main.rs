// Director runs steps; Builder validates.
struct Report {
    format: String,
    rows: Vec<String>,
}
struct Builder {
    format: Option<String>,
    rows: Vec<String>,
}
impl Builder {
    fn new() -> Self { Self { format: None, rows: vec![] } }
    fn format(mut self, f: &str) -> Self { self.format = Some(f.into()); self }
    fn row(mut self, r: &str) -> Self { self.rows.push(r.into()); self }
    fn build(self) -> Report {
        Report { format: self.format.expect("incomplete"), rows: self.rows }
    }
}
fn main() {
    let r = Builder::new().format("pdf").row("a").row("b").row("c").build();
    println!("[Builder] Monthly report ({})", r.format);
    println!("[Builder] Rows: {}", r.rows.join(","));
    println!("[Builder] Footer: {} rows, done", r.rows.len());
}
