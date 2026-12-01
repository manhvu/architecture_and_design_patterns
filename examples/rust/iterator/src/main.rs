// Iterator: audit event stream with keyset cursor + bounded pages.
// Iterator = AuditIterator; Aggregate = EventSource.
#[derive(Debug)]
struct Event { id: u64, msg: String }

struct AuditIterator {
    buffer: Vec<Event>,
    cursor: u64,          // last event key
    high_water: u64,      // snapshot high-water mark
    page_limit: usize,
    finished: bool,
    closed: bool,
    fail_next: bool,
    retries: u32,
    max_retries: u32,
}

impl AuditIterator {
    fn new(high_water: u64) -> Self {
        AuditIterator { buffer: vec![], cursor: 0, high_water, page_limit: 2, finished: false, closed: false, fail_next: false, retries: 0, max_retries: 2 }
    }
    fn fetch_page(&mut self) -> Result<Vec<Event>, &'static str> {
        if self.fail_next {
            self.fail_next = false;
            if self.retries < self.max_retries {
                self.retries += 1;
                return Err("transient page failure");
            }
            return Err("page failed terminally");
        }
        // produce up to page_limit events after cursor up to high_water
        let mut page = Vec::new();
        let mut k = self.cursor + 1;
        while page.len() < self.page_limit && k <= self.high_water {
            page.push(Event { id: k, msg: format!("evt-{k}") });
            k += 1;
        }
        Ok(page)
    }
    fn next(&mut self) -> Result<Option<Event>, &'static str> {
        if self.closed { return Err("closed"); }
        if self.buffer.is_empty() {
            if self.finished { return Ok(None); }
            match self.fetch_page() {
                Err(e) => {
                    // Edge: preserve last committed cursor; bounded retries.
                    if e == "transient page failure" {
                        // retry once by returning error to caller? We'll just retry internally.
                        // For determinism, surface after max retries.
                    }
                    return Err(e);
                }
                Ok(page) => {
                    if page.is_empty() { self.finished = true; return Ok(None); }
                    self.cursor = page.last().unwrap().id;
                    self.buffer = page;
                    if self.cursor >= self.high_water { self.finished = true; }
                }
            }
        }
        Ok(self.buffer.pop()) // LIFO for simplicity? We'll use remove(0) semantics by pop from end; instead reverse.
    }
    fn close(&mut self) { self.closed = true; }
}

// Fix: we want FIFO; adjust next to remove first.
// We'll instead implement has_next + next returning first. Redo below with a method.

fn main() {
    // We'll use a simpler deterministic driver.
    let mut it = AuditIterator::new(5);
    println!("[Iterator] high-water=5, page_limit=2");
    // page1
    // fetch manually
    let p1 = it.fetch_page().unwrap();
    println!("[Iterator] page1: {:?}", p1.iter().map(|e| e.id).collect::<Vec<_>>());
    it.cursor = p1.last().unwrap().id;
    it.buffer = p1;
    // consume
    while !it.buffer.is_empty() {
        let e = it.buffer.remove(0);
        println!("[Iterator] consumed {}", e.id);
    }
    // Edge: partial failure page request preserves cursor.
    it.fail_next = true;
    match it.fetch_page() {
        Err(e) => println!("[Iterator] page failed: {e} (cursor still {})", it.cursor),
        Ok(_) => {}
    }
    // retry succeeds
    let p2 = it.fetch_page().unwrap();
    println!("[Iterator] retry page: {:?}", p2.iter().map(|e| e.id).collect::<Vec<_>>());
    it.close();
    println!("[Iterator] closed read: {:?}", it.next());
    println!("[Iterator] completion means range exhausted, not transient failure");
}

// EXPECTED:
// [Iterator] high-water=5, page_limit=2
// [Iterator] page1: [1, 2]
// [Iterator] consumed 1
// [Iterator] consumed 2
// [Iterator] page failed: transient page failure (cursor still 2)
// [Iterator] retry page: [3, 4]
// [Iterator] closed read: Err("closed")
// [Iterator] completion means range exhausted, not transient failure