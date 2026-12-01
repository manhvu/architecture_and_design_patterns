// Memento: versioned graph editor history.
// Role mapping: GraphEditor originator; Memento; History caretaker.
// Edge cases: memory (bounded history), concurrency (version conflict), partial failure (validate before swap).

class GraphState {
  final Map<String, String> nodes;
  GraphState(Map<String, String> n) : nodes = Map.from(n);
  GraphState copy() => GraphState(nodes);
}

class Memento {
  final int schemaVersion;
  final int baseVersion;
  final GraphState state;
  Memento(this.schemaVersion, this.baseVersion, this.state);
}

class GraphEditor {
  static const currentSchema = 1;
  GraphState _graph;
  int version;
  GraphEditor(this._graph, this.version);
  Memento capture() => Memento(currentSchema, version, _graph.copy());
  void replaceModelAtomically(GraphState candidate) => _graph = candidate;
  GraphState get graph => _graph;
  static GraphEditor fromValidatedSnapshot(Memento m) {
    if (m.schemaVersion != currentSchema) throw StateError('schema mismatch');
    return GraphEditor(m.state.copy(), m.baseVersion);
  }
}

class History {
  final int capacity;
  final List<Memento> _stack = [];
  History({this.capacity = 2});
  void push(Memento m) {
    _stack.add(m);
    if (_stack.length > capacity) _stack.removeAt(0);
  }
  Memento? pop() => _stack.isEmpty ? null : _stack.removeLast();
  int get size => _stack.length;
}

void main() {
  final editor = GraphEditor(GraphState({'a': 'nodeA'}), 1);
  final history = History(capacity: 2);
  final m1 = editor.capture();
  history.push(m1);
  editor.replaceModelAtomically(GraphState({'a': 'nodeA', 'b': 'nodeB'}));
  editor.version = 2;
  print('[Memento] Draft after edit: ${editor.graph.nodes}');
  // undo
  final snap = history.pop()!;
  final candidate = GraphEditor.fromValidatedSnapshot(snap);
  if (snap.baseVersion != 2) {
    // version conflict check: baseVersion 1 != current saved 2
    print('[Memento] Version conflict: base=${snap.baseVersion} current=2 (requires merge)');
  } else {
    editor.replaceModelAtomically(candidate.graph);
  }
  // partial failure: invalid schema
  final bad = Memento(999, 1, GraphState({'x': 'y'}));
  try {
    GraphEditor.fromValidatedSnapshot(bad);
  } catch (e) {
    print('[Memento] Restore validation failed: $e (no swap)');
  }
  // memory bounded history
  history.push(editor.capture());
  history.push(editor.capture());
  history.push(editor.capture());
  print('[Memento] History bounded: ${history.size} (capacity 2)');
  // restore valid same version
  final editor2 = GraphEditor(GraphState({'a': 'nodeA'}), 1);
  final h2 = History();
  final snap2 = editor2.capture();
  h2.push(snap2);
  final cand2 = GraphEditor.fromValidatedSnapshot(snap2);
  if (snap2.baseVersion == 1) {
    editor2.replaceModelAtomically(cand2.graph);
    print('[Memento] Restored draft: ${editor2.graph.nodes} (no deployment)');
  }
}
// EXPECTED:
// [Memento] Draft after edit: {a: nodeA, b: nodeB}
// [Memento] Version conflict: base=1 current=2 (requires merge)
// [Memento] Restore validation failed: Bad state: schema mismatch (no swap)
// [Memento] History bounded: 2 (capacity 2)
// [Memento] Restored draft: {a: nodeA} (no deployment)
