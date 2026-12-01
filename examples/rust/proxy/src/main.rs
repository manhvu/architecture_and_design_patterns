// Proxy: DocumentProxy lazy-loads preference doc, auth before fetch, single-flight.
// Subject = Document trait; RealSubject = RealDocument; Proxy = DocumentProxy.
trait Document { fn read(&mut self, field: &str) -> Result<String, &'static str>; }

struct RealDocument { name: String, data: String }
impl RealDocument {
    fn fetch(key: &str) -> Self {
        println!("[Proxy] fetching {key} from db");
        RealDocument { name: key.to_string(), data: format!("value-for-{key}") }
    }
    fn read(&self, field: &str) -> String { format!("{}={}", field, self.data) }
}

struct DocumentProxy {
    key: String,
    session_open: bool,
    allowed: bool,
    real: Option<RealDocument>,
    load_attempts: u32,
    max_attempts: u32,
    failed_terminal: bool,
}

impl Document for DocumentProxy {
    fn read(&mut self, field: &str) -> Result<String, &'static str> {
        // Edge: lifecycle - session closed -> error.
        if !self.session_open { return Err("session closed"); }
        // Edge: authorization before fetch.
        if !self.allowed { return Err("access denied"); }
        // load once / single-flight
        if self.real.is_none() {
            if self.failed_terminal { return Err("load failed (terminal)"); }
            if self.load_attempts >= self.max_attempts {
                self.failed_terminal = true;
                return Err("load failed (terminal)");
            }
            self.load_attempts += 1;
            // Edge: retry bounded; if attempt fails, coherent state.
            if self.key == "timeout" && self.load_attempts == 1 {
                println!("[Proxy] load timed out (attempt {})", self.load_attempts);
                // leave real None, allow retry
            } else {
                let real = RealDocument::fetch(&self.key);
                self.real = Some(real);
            }
        }
        match &self.real {
            Some(d) => Ok(d.read(field)),
            None => Err("not loaded"),
        }
    }
}

fn main() {
    // success cached
    let mut p = DocumentProxy { key: "prefs".into(), session_open: true, allowed: true, real: None, load_attempts: 0, max_attempts: 2, failed_terminal: false };
    println!("[Proxy] {}", p.read("theme").unwrap());
    println!("[Proxy] {}", p.read("theme").unwrap()); // cached, no fetch
    // Edge: retry bounded after timeout
    let mut p2 = DocumentProxy { key: "timeout".into(), session_open: true, allowed: true, real: None, load_attempts: 0, max_attempts: 2, failed_terminal: false };
    let r = p2.read("theme");
    println!("[Proxy] first read: {:?}", r);
    let r2 = p2.read("theme"); // retry
    println!("[Proxy] second read: {:?}", r2);
    // Edge: session closed
    let mut p3 = DocumentProxy { key: "prefs".into(), session_open: false, allowed: true, real: None, load_attempts: 0, max_attempts: 2, failed_terminal: false };
    println!("[Proxy] closed session read: {:?}", p3.read("theme"));
    // Edge: terminal failure after max attempts
    let mut p4 = DocumentProxy { key: "timeout".into(), session_open: true, allowed: true, real: None, load_attempts: 0, max_attempts: 1, failed_terminal: false };
    let _ = p4.read("theme");
    println!("[Proxy] terminal retry: {:?}", p4.read("theme"));
}

// EXPECTED:
// [Proxy] fetching prefs from db
// [Proxy] theme=value-for-prefs
// [Proxy] theme=value-for-prefs
// [Proxy] load timed out (attempt 1)
// [Proxy] first read: Err("not loaded")
// [Proxy] fetching timeout from db
// [Proxy] second read: Ok("theme=value-for-timeout")
// [Proxy] closed session read: Err("session closed")
// [Proxy] load timed out (attempt 1)
// [Proxy] terminal retry: Err("load failed (terminal)")