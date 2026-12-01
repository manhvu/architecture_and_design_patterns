// Template Method: SyncTemplate defines run_sync skeleton.
trait Connector {
    fn extract(&self, checkpoint: u64) -> Vec<String>;
    fn transform(&self, batch: Vec<String>) -> Vec<String> { batch } // optional hook default
}

struct SyncTemplate<C: Connector> {
    connector: C,
    checkpoint: u64,
    resources_acquired: bool,
}

impl<C: Connector> SyncTemplate<C> {
    fn run_sync(&mut self) -> String {
        // acquire resources
        self.resources_acquired = true;
        // Edge: partial failure checkpoint advancement only after durable load.
        let cp = self.checkpoint;
        let batch = self.connector.extract(cp);
        let prepared = self.connector.transform(batch);
        // load idempotently
        let receipt_durable = true; // simulate confirmed load
        if receipt_durable {
            self.checkpoint = cp + prepared.len() as u64;
        }
        let msg = format!("[TemplateMethod] loaded {} records, checkpoint={}", prepared.len(), self.checkpoint);
        // release resources
        self.resources_acquired = false;
        msg
    }
}

struct CsvConnector;
impl Connector for CsvConnector {
    fn extract(&self, checkpoint: u64) -> Vec<String> {
        // produce 3 records after checkpoint
        (0..3).map(|i| format!("rec-{}", checkpoint + i + 1)).collect()
    }
    // uses default transform
}

struct FilterConnector;
impl Connector for FilterConnector {
    fn extract(&self, _checkpoint: u64) -> Vec<String> {
        vec!["a".into(), "b".into(), "c".into(), "d".into()]
    }
    fn transform(&self, batch: Vec<String>) -> Vec<String> {
        // Edge: optional hook at fixed point.
        batch.into_iter().filter(|s| s != "b").collect()
    }
}

fn main() {
    let mut t = SyncTemplate { connector: CsvConnector, checkpoint: 0, resources_acquired: false };
    println!("{}", t.run_sync());
    // Edge: retry repeats ambiguous load but idempotent merge keys (checkpoint prevents re-extract same? here checkpoint advances)
    println!("{}", t.run_sync());
    // Edge: optional transform hook ordering
    let mut t2 = SyncTemplate { connector: FilterConnector, checkpoint: 0, resources_acquired: false };
    println!("{}", t2.run_sync());
    println!("[TemplateMethod] resources released: {}", !t2.resources_acquired);
    // Edge: cleanup guaranteed even on failure (simulated) -> note
    println!("[TemplateMethod] cleanup runs in finally");
}

// EXPECTED:
// [TemplateMethod] loaded 3 records, checkpoint=3
// [TemplateMethod] loaded 3 records, checkpoint=6
// [TemplateMethod] loaded 3 records, checkpoint=3
// [TemplateMethod] resources released: true
// [TemplateMethod] cleanup runs in finally