// Singleton: one process-wide RateLimitRegistry coordinator.
// Get Instance = registry(); The One Instance = static OnceLock cell.
use std::collections::HashMap;
use std::sync::{Mutex, OnceLock};

struct Bucket { tokens: u32 }

struct Registry {
    buckets: HashMap<String, Bucket>,
    capacity: usize,
}

static CELL: OnceLock<Mutex<Registry>> = OnceLock::new();

fn initialize(clock_ok: bool, snapshot_ok: bool) -> Result<&'static Mutex<Registry>, &'static str> {
    if !clock_ok {
        return Err("clock initialization failed");
    }
    if !snapshot_ok {
        return Err("snapshot initialization failed");
    }
    Ok(CELL.get_or_init(|| {
        Mutex::new(Registry {
            buckets: HashMap::new(),
            capacity: 2,
        })
    }))
}

fn take(reg: &Mutex<Registry>, key: &str, cost: u32) -> bool {
    let mut g = reg.lock().unwrap();
    let b = g.buckets.entry(key.to_string()).or_insert(Bucket { tokens: 5 });
    if b.tokens >= cost {
        b.tokens -= cost;
        true
    } else {
        false
    }
}

fn evict_over_budget(reg: &Mutex<Registry>) {
    let mut g = reg.lock().unwrap();
    while g.buckets.len() > g.capacity {
        if let Some(k) = g.buckets.keys().next().cloned() {
            g.buckets.remove(&k);
        } else {
            break;
        }
    }
}

fn main() {
    match initialize(false, true) {
        Err(e) => println!("[Singleton] partial init rejected: {e}"),
        Ok(_) => println!("[Singleton] unexpected init success"),
    }
    let r1 = initialize(true, true).unwrap();
    let r2 = initialize(true, true).unwrap();
    let same = std::ptr::eq(r1, r2);
    println!("[Singleton] same instance: {same}");

    for i in 0..4 {
        let key = format!("client-{i}");
        let allowed = take(r1, &key, 1);
        println!("[Singleton] take {key}: {allowed}");
    }
    evict_over_budget(r1);
    let remaining = r1.lock().unwrap().buckets.len();
    println!("[Singleton] buckets after eviction: {remaining}");
    let count = r1.lock().unwrap().buckets.len();
    println!("[Singleton] write count surrogate: {count}");
}

// EXPECTED:
// [Singleton] partial init rejected: clock initialization failed
// [Singleton] same instance: true
// [Singleton] take client-0: true
// [Singleton] take client-1: true
// [Singleton] take client-2: true
// [Singleton] take client-3: true
// [Singleton] buckets after eviction: 2
// [Singleton] write count surrogate: 2