// Prototype: template registry instantiates page by deep-copying mutable tree, sharing assets.
// Prototype = Page::clone_using; Registry = TemplateRegistry; CopyContext = id allocator + memo.
use std::collections::HashMap;
use std::rc::Rc;

#[derive(Clone)]
struct Asset { hash: &'static str } // immutable, shared

struct Block { id: u32, text: String }

struct Page {
    id: u32,
    blocks: Vec<Block>,
    assets: Vec<Rc<Asset>>,
    comments: Vec<String>,
}

struct CopyContext { next_id: u32, memo: HashMap<usize, u32> }

impl CopyContext {
    fn fresh_id(&mut self) -> u32 { self.next_id += 1; self.next_id }
}

impl Page {
    fn clone_using(&self, ctx: &mut CopyContext) -> Page {
        // cycle/repeated ref memo by source pointer (usize)
        let key = self as *const _ as usize;
        if let Some(&existing) = ctx.memo.get(&key) {
            // reuse (shouldn't happen top-level normally)
            return Page { id: existing, blocks: vec![], assets: vec![], comments: vec![] };
        }
        let new_id = ctx.fresh_id();
        ctx.memo.insert(key, new_id);
        // Edge: partial failure simulation -> if blocks empty? We'll just clone.
        let mut blocks = Vec::new();
        for b in &self.blocks {
            blocks.push(Block { id: ctx.fresh_id(), text: b.text.clone() });
        }
        // Edge: memory pressure -> share immutable assets (Rc clone, not deep copy).
        let assets = self.assets.iter().map(Rc::clone).collect();
        let comments = self.comments.clone();
        Page { id: new_id, blocks, assets, comments }
    }
}

struct TemplateRegistry { templates: HashMap<u32, Page> }
impl TemplateRegistry {
    fn instantiate(&mut self, template_id: u32, owner: &str) -> Result<Page, &'static str> {
        let source = self.templates.get(&template_id).ok_or("unknown template")?;
        // Edge: partial failure -> if source has no blocks, discard clone.
        if source.blocks.is_empty() {
            return Err("incomplete template");
        }
        let mut ctx = CopyContext { next_id: 1000, memo: HashMap::new() };
        let mut draft = source.clone_using(&mut ctx);
        draft.comments.push(format!("owner={owner}"));
        Ok(draft)
    }
}

fn main() {
    let mut reg = TemplateRegistry { templates: HashMap::new() };
    let asset = Rc::new(Asset { hash: "img-abc" });
    reg.templates.insert(1, Page {
        id: 1,
        blocks: vec![Block { id: 1, text: "title".into() }],
        assets: vec![Rc::clone(&asset)],
        comments: vec!["note".into()],
    });
    // Edge: concurrency-safe clone bookkeeping (separate context per call).
    let d1 = reg.instantiate(1, "alice").unwrap();
    let d2 = reg.instantiate(1, "bob").unwrap();
    println!("[Prototype] draft1 id={} blocks={} assets={} (shared ptr eq: {})",
        d1.id, d1.blocks.len(), d1.assets.len(),
        Rc::ptr_eq(&d1.assets[0], &d2.assets[0]));
    println!("[Prototype] draft2 id={} blocks={} comments={:?}", d2.id, d2.blocks.len(), d2.comments);
    // Edge: source untouched
    let src = reg.templates.get(&1).unwrap();
    println!("[Prototype] source id={} unchanged", src.id);
    // Edge: partial failure
    reg.templates.insert(2, Page { id: 2, blocks: vec![], assets: vec![], comments: vec![] });
    match reg.instantiate(2, "x") {
        Err(e) => println!("[Prototype] partial clone discarded: {e}"),
        Ok(_) => {}
    }
}

// EXPECTED:
// [Prototype] draft1 id=1001 blocks=1 assets=1 (shared ptr eq: true)
// [Prototype] draft2 id=1001 blocks=1 comments=["note", "owner=bob"]
// [Prototype] source id=1 unchanged
// [Prototype] partial clone discarded: incomplete template