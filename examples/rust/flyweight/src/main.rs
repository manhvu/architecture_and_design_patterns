// Flyweight: IconStyleFactory interns immutable styles by visual key.
// Flyweight = FontStyle; Factory = StyleFactory; Context = Marker.
use std::collections::HashMap;
use std::rc::Rc;

#[derive(Clone)]
struct Style { icon: &'static str, palette: u32, font: &'static str }

struct StyleFactory {
    cache: HashMap<String, Rc<Style>>,
    capacity: usize,
    fallback: Rc<Style>,
}

impl StyleFactory {
    fn new() -> Self {
        StyleFactory {
            cache: HashMap::new(),
            capacity: 2,
            fallback: Rc::new(Style { icon: "fallback", palette: 0, font: "default" }),
        }
    }
    fn intern(&mut self, key: &str, loader_ok: bool) -> Rc<Style> {
        // Edge: partial failure -> bounded fallback instead of broken cached object.
        if !loader_ok {
            return Rc::clone(&self.fallback);
        }
        if let Some(s) = self.cache.get(key) {
            return Rc::clone(s); // Edge: concurrency safe publish after fully decoded (single-threaded sim)
        }
        let s = Rc::new(Style { icon: "icon", palette: 1, font: "font" });
        // Edge: memory pressure -> evict when over budget.
        if self.cache.len() >= self.capacity {
            // remove one entry
            if let Some(k) = self.cache.keys().next().cloned() {
                self.cache.remove(&k);
            }
        }
        self.cache.insert(key.to_string(), Rc::clone(&s));
        s
    }
}

struct Marker { pos: (i32,i32), heading: i32, vehicle: String, style: Rc<Style> }

impl Marker {
    fn render(&self) -> String {
        format!("marker {} at {:?} rot {} style={}", self.vehicle, self.pos, self.heading, self.style.icon)
    }
}

fn main() {
    let mut factory = StyleFactory::new();
    // Edge: simultaneous requests for one style -> same Rc (single allocation).
    let s1 = factory.intern("k1", true);
    let s2 = factory.intern("k1", true);
    println!("[Flyweight] same style ptr: {}", Rc::ptr_eq(&s1, &s2));
    // render markers sharing style
    let m = Marker { pos: (10,20), heading: 90, vehicle: "V1".into(), style: s1 };
    println!("[Flyweight] {}", m.render());
    // Edge: partial failure (icon cannot load) -> fallback.
    let fb = factory.intern("broken", false);
    println!("[Flyweight] fallback style: {}", fb.icon);
    // Edge: memory pressure eviction
    let _ = factory.intern("k2", true);
    let _ = factory.intern("k3", true);
    println!("[Flyweight] cache size bounded: {}", factory.cache.len());
}

// EXPECTED:
// [Flyweight] same style ptr: true
// [Flyweight] marker V1 at (10, 20) rot 90 style=icon
// [Flyweight] fallback style: fallback
// [Flyweight] cache size bounded: 2