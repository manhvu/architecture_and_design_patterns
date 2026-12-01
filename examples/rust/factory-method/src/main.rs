// Factory Method: ImportJob creator opens upload, obtains connector via createConnector.
// Creator = ImportJob (run workflow), ConcreteCreators = TenantAJob/TenantBJob.
// Product = Connector trait, ConcreteProducts = ConnectorA/ConnectorB.
trait Connector {
    fn write_batch(&self, n: usize, key: &str) -> String;
    fn close(&self) -> &'static str;
}

struct ConnectorA { creds: &'static str }
impl Connector for ConnectorA {
    fn write_batch(&self, n: usize, key: &str) -> String {
        format!("[Factory-Method] ConnectorA wrote {n} records (key={key}, creds={})", self.creds)
    }
    fn close(&self) -> &'static str { "[Factory-Method] ConnectorA closed" }
}

struct ConnectorB { endpoint: &'static str }
impl Connector for ConnectorB {
    fn write_batch(&self, n: usize, key: &str) -> String {
        format!("[Factory-Method] ConnectorB wrote {n} records (key={key}, ep={})", self.endpoint)
    }
    fn close(&self) -> &'static str { "[Factory-Method] ConnectorB closed" }
}

trait ImportJob {
    fn create_connector(&self, tenant: &str) -> Box<dyn Connector>;
    fn run(&self, tenant: &str, records: usize, key: &str) {
        // Edge: partial failure -> close temp resources before retryable error.
        let connector = self.create_connector(tenant);
        // validate
        if records == 0 {
            println!("[Factory-Method] validation failed: empty batch");
            println!("{}", connector.close());
            return;
        }
        println!("{}", connector.write_batch(records, key));
        // Edge: retry reuses import key; fresh connector does not reset offset.
        println!("{}", connector.close());
    }
}

struct TenantAJob;
impl ImportJob for TenantAJob {
    fn create_connector(&self, _tenant: &str) -> Box<dyn Connector> {
        Box::new(ConnectorA { creds: "tenant-a-secret" })
    }
}

struct TenantBJob;
impl ImportJob for TenantBJob {
    fn create_connector(&self, _tenant: &str) -> Box<dyn Connector> {
        Box::new(ConnectorB { endpoint: "https://b.example" })
    }
}

fn main() {
    // Edge: concurrency-safe per-job connector (distinct instances).
    let a = TenantAJob;
    let b = TenantBJob;
    a.run("tenantA", 3, "imp-1");
    b.run("tenantB", 2, "imp-2");
    // Edge: retry reuses key, empty batch partial failure.
    a.run("tenantA", 0, "imp-1");
}

// EXPECTED:
// [Factory-Method] ConnectorA wrote 3 records (key=imp-1, creds=tenant-a-secret)
// [Factory-Method] ConnectorA closed
// [Factory-Method] ConnectorB wrote 2 records (key=imp-2, ep=https://b.example)
// [Factory-Method] ConnectorB closed
// [Factory-Method] validation failed: empty batch
// [Factory-Method] ConnectorA closed