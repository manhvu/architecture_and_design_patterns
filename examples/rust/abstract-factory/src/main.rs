// Abstract Factory: cloud-specific factory creates network/queue/store bundle.
// AbstractFactory = CloudFactory trait; ConcreteFactories = AwsFactory/GcpFactory.
// AbstractProducts = Network/Queue/Store; EnvironmentPlanner wires topology.
use std::sync::{Mutex, OnceLock};

trait Network { fn name(&self) -> &'static str; }
trait Queue { fn name(&self) -> &'static str; }
trait Store { fn name(&self) -> &'static str; }

struct AwsNet; impl Network for AwsNet { fn name(&self) -> &'static str { "aws-net" } }
struct AwsQueue; impl Queue for AwsQueue { fn name(&self) -> &'static str { "aws-queue" } }
struct AwsStore; impl Store for AwsStore { fn name(&self) -> &'static str { "aws-store" } }

struct GcpNet; impl Network for GcpNet { fn name(&self) -> &'static str { "gcp-net" } }
struct GcpQueue; impl Queue for GcpQueue { fn name(&self) -> &'static str { "gcp-queue" } }
struct GcpStore; impl Store for GcpStore { fn name(&self) -> &'static str { "gcp-store" } }

struct Bundle {
    network: String,
    queue: String,
    store: String,
    region: &'static str,
}

trait CloudFactory {
    fn describe_family(&self, env: &str) -> (String, String, String);
    fn create(&self, env: &str) -> Bundle;
}

struct AwsFactory;
impl CloudFactory for AwsFactory {
    fn describe_family(&self, env: &str) -> (String, String, String) {
        (format!("aws-net-{env}"), format!("aws-queue-{env}"), format!("aws-store-{env}"))
    }
    fn create(&self, env: &str) -> Bundle {
        let (n, q, s) = self.describe_family(env);
        Bundle { network: n, queue: q, store: s, region: "us-east-1" }
    }
}

struct GcpFactory;
impl CloudFactory for GcpFactory {
    fn describe_family(&self, env: &str) -> (String, String, String) {
        (format!("gcp-net-{env}"), format!("gcp-queue-{env}"), format!("gcp-store-{env}"))
    }
    fn create(&self, env: &str) -> Bundle {
        let (n, q, s) = self.describe_family(env);
        Bundle { network: n, queue: q, store: s, region: "us-central1" }
    }
}

// Shared factory cache (concurrency-safe via OnceLock).
static CACHE: OnceLock<Mutex<std::collections::HashMap<String, String>>> = OnceLock::new();

fn factory_for(platform: &str) -> Box<dyn CloudFactory> {
    match platform {
        "aws" => Box::new(AwsFactory),
        _ => Box::new(GcpFactory),
    }
}

fn validate(plan: &(String, String, String)) -> bool {
    plan.0.starts_with("aws") == plan.1.starts_with("aws") && plan.0.starts_with("aws") == plan.2.starts_with("aws")
        || (plan.0.starts_with("gcp") && plan.1.starts_with("gcp") && plan.2.starts_with("gcp"))
}

fn provision(platform: &str, env: &str) -> Result<Bundle, &'static str> {
    let factory = factory_for(platform);
    let plan = factory.describe_family(env);
    // Edge: family validation before remote calls.
    if !validate(&plan) {
        return Err("incompatible family");
    }
    // Edge: partial failure journal (simulate queue creation fails for env "fail").
    if env == "fail" {
        println!("[Abstract-Factory] journal: network created, queue failed -> cleanup");
        return Err("queue creation failed");
    }
    // Edge: retries reuse env-scoped names (idempotency token = env).
    let bundle = factory.create(env);
    // cache init
    let cache = CACHE.get_or_init(|| Mutex::new(std::collections::HashMap::new()));
    let mut c = cache.lock().unwrap();
    c.insert(env.to_string(), platform.to_string());
    Ok(bundle)
}

fn main() {
    // success
    let b = provision("aws", "prod").unwrap();
    println!("[Abstract-Factory] bundle: {} / {} / {} @ {}", b.network, b.queue, b.store, b.region);
    // Edge: partial failure
    match provision("aws", "fail") {
        Err(e) => println!("[Abstract-Factory] provisioning failed: {e}"),
        Ok(_) => {}
    }
    // Edge: retry adopts existing (idempotent names)
    let b2 = provision("aws", "prod").unwrap();
    println!("[Abstract-Factory] retry bundle: {} (same names)", b2.network);
    // Edge: concurrency cache single init
    let c = CACHE.get().unwrap();
    println!("[Abstract-Factory] cache entries: {}", c.lock().unwrap().len());
}

// EXPECTED:
// [Abstract-Factory] bundle: aws-net-prod / aws-queue-prod / aws-store-prod @ us-east-1
// [Abstract-Factory] journal: network created, queue failed -> cleanup
// [Abstract-Factory] provisioning failed: queue creation failed
// [Abstract-Factory] retry bundle: aws-net-prod (same names)
// [Abstract-Factory] cache entries: 1