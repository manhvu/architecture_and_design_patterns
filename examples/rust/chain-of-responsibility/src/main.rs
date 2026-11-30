// Handler chain: Level1 -> Level2. Client sends to the head only.
trait Handler {
    fn handle(&self, severity: u32);
}

struct Level1 {
    next: Box<dyn Handler>,
}

// Head of chain: severity 1 stays, the rest forward to successor.
impl Handler for Level1 {
    fn handle(&self, severity: u32) {
        if severity <= 1 {
            println!("[ChainOfResponsibility] Level1 handled ticket (severity {severity})");
        } else {
            println!("[ChainOfResponsibility] Level1 passing ticket (severity {severity})");
            self.next.handle(severity);
        }
    }
}

struct Level2;
impl Handler for Level2 {
    fn handle(&self, severity: u32) {
        println!("[ChainOfResponsibility] Level2 handled ticket (severity {severity})");
    }
}

fn main() {
    let chain = Level1 { next: Box::new(Level2) };
    chain.handle(2);
}
