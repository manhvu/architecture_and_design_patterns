// Flyweight = font style record shared across glyphs (Rc-shared).
// Factory = StyleFactory caches one record per style name.
// Context = lightweight Glyph (position + style reference).
use std::collections::HashMap;
use std::rc::Rc;

// Flyweight: the shared, heavy, reusable state.
struct FontStyle {
    name: String,
    data: String,
}

// Factory: hands out the same record for repeat style requests.
struct StyleFactory {
    cache: HashMap<String, Rc<FontStyle>>,
}

impl StyleFactory {
    fn new() -> Self {
        StyleFactory { cache: HashMap::new() }
    }

    fn style(&mut self, name: &str) -> Rc<FontStyle> {
        if let Some(s) = self.cache.get(name) {
            return Rc::clone(s);
        }
        let s = Rc::new(FontStyle {
            name: name.to_string(),
            data: format!("{name}-font-data"),
        });
        self.cache.insert(name.to_string(), Rc::clone(&s));
        s
    }

    fn shared_count(&self) -> usize {
        self.cache.len()
    }
}

// Context: tiny per-item data plus a shared Flyweight reference.
struct Glyph {
    pos: u32,
    style: Rc<FontStyle>,
}

fn main() {
    // Client renders 1000 glyphs through the factory: only 2 shared records.
    let mut factory = StyleFactory::new();
    let mut glyphs: Vec<Glyph> = Vec::with_capacity(1000);
    for i in 1..=1000u32 {
        let name = if i % 2 == 0 { "bold" } else { "italic" };
        glyphs.push(Glyph { pos: i, style: factory.style(name) });
    }
    let total = glyphs.len();
    let shared = factory.shared_count();
    let _ = (&glyphs[0].pos, &glyphs[0].style.name, &glyphs[0].style.data);
    println!("[Flyweight] Total glyphs: {total}, shared styles: {shared}");
    println!("[Flyweight] Reused font data {} times", total - shared);
}
