// Originator = Editor (makes/restores). Memento = Snapshot (opaque clone).
// Caretaker = variable in main, stored without inspection.
#[derive(Clone)]
struct Snapshot {
    text: String,
}

struct Editor {
    text: String,
}

impl Editor {
    // Originator: only Editor packs and unpacks the snapshot.
    fn save(&self) -> Snapshot {
        Snapshot { text: self.text.clone() }
    }
    fn restore(&mut self, snap: Snapshot) {
        self.text = snap.text;
    }
}

fn main() {
    let mut editor = Editor { text: "Hello".to_string() };
    println!("[Memento] Draft: {}", editor.text);
    let snap = editor.save();
    editor.text = "Hello World".to_string();
    println!("[Memento] Draft: {}", editor.text);
    editor.restore(snap);
    println!("[Memento] Restored: {}", editor.text);
}
