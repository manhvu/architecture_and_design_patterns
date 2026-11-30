// Originator = Editor (makes/restores). Memento = EditorSnapshot (opaque).
// Caretaker = history list in main, stored without inspection.
class EditorSnapshot {
  final String _text;
  EditorSnapshot(this._text);
}

class Editor {
  String _text = '';
  void type(String text) => _text = text;
  // Originator: only Editor packs and unpacks the snapshot.
  EditorSnapshot save() => EditorSnapshot(_text);
  void restore(EditorSnapshot snap) => _text = snap._text;
  String get text => _text;
}

void main() {
  final editor = Editor();
  editor.type('Hello');
  print('[Memento] Draft: ${editor.text}');
  final snap = editor.save();
  editor.type('Hello World');
  print('[Memento] Draft: ${editor.text}');
  editor.restore(snap);
  print('[Memento] Restored: ${editor.text}');
}
