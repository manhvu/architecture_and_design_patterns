// Component = Entry trait (shared size step).
// Leaf = FileEntry (own size). Composite = Folder (sums children).
// Component: the contract clients use for files and folders alike.
trait Entry {
    fn size(&self) -> u32;
    fn name(&self) -> &'static str;
}

// Leaf: a single item reporting its own size.
struct FileEntry {
    name: &'static str,
    kb: u32,
}

impl Entry for FileEntry {
    fn size(&self) -> u32 {
        self.kb
    }
    fn name(&self) -> &'static str {
        self.name
    }
}

// Composite: holds child entries and totals them recursively.
struct Folder {
    name: &'static str,
    children: Vec<Box<dyn Entry>>,
}

impl Entry for Folder {
    fn size(&self) -> u32 {
        self.children.iter().map(|c| c.size()).sum()
    }
    fn name(&self) -> &'static str {
        self.name
    }
}

fn main() {
    // Client builds the tree: root holds file-a plus docs/file-b.
    let docs = Folder {
        name: "docs",
        children: vec![Box::new(FileEntry { name: "file-b", kb: 250 })],
    };
    let root = Folder {
        name: "root",
        children: vec![
            Box::new(FileEntry { name: "file-a", kb: 100 }),
            Box::new(docs),
        ],
    };
    // Client treats the whole tree through the one size step.
    println!("[Composite] root contains file-a (100 KB) and docs/file-b (250 KB)");
    println!("[Composite] Total size: {} KB", root.size());
    debug_assert_eq!(root.name(), "root");
}
