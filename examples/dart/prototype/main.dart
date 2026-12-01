// Prototype: clone page templates with shared immutable assets.
// Role mapping: PrototypeRegistry stores templates; Page.cloneUsing context.
// Edge cases: memory (share assets), concurrency (per-clone ids), partial failure (discard incomplete).

class Asset {
  final String hash;
  Asset(this.hash);
  // immutable shared
}

class Block {
  final String text;
  Block(this.text);
  Block clone() => Block(text);
}

class Page {
  int id;
  String owner;
  List<Block> blocks;
  List<Asset> assets;
  List<String> comments;
  Page(this.id, this.owner, this.blocks, this.assets, this.comments);

  Page cloneUsing(int Function() newId, {bool fail = false}) {
    final copy = Page(newId(), owner, [], [], []);
    // memo for cycles not needed here
    if (fail) throw StateError('copy failed mid-clone');
    copy.blocks = blocks.map((b) => b.clone()).toList();
    copy.assets = List.from(assets); // share immutable
    copy.comments = List.from(comments);
    return copy;
  }
}

class TemplateRegistry {
  final Map<String, Page> _templates = {};
  int _nextId = 100;
  void register(String id, Page p) => _templates[id] = p;
  Page instantiate(String templateId, String owner) {
    final source = _templates[templateId]!;
    final clone = source.cloneUsing(() => _nextId++);
    clone.owner = owner;
    return clone;
  }
}

void main() {
  final reg = TemplateRegistry();
  final base = Page(1, 'system', [Block('title'), Block('body')], [Asset('img-hash')], ['c1']);
  reg.register('tpl', base);
  final fast = reg.instantiate('tpl', 'alice');
  final strong = reg.instantiate('tpl', 'bob');
  print('[Prototype] Base template id=${base.id} blocks=${base.blocks.length} assets=${base.assets.length}');
  print('[Prototype] Clone A id=${fast.id} owner=${fast.owner} blocks=${fast.blocks.length} sharedAssets=${identical(fast.assets[0], base.assets[0])}');
  print('[Prototype] Clone B id=${strong.id} owner=${strong.owner} comments=${strong.comments.length}');
  // concurrency: distinct ids
  print('[Prototype] Distinct clone ids: ${fast.id != strong.id}');
  // partial failure: discard incomplete clone
  try {
    base.cloneUsing(() => 999, fail: true);
  } catch (e) {
    print('[Prototype] Partial failure: $e (source untouched blocks=${base.blocks.length})');
  }
  // memory: assets shared not duplicated
  print('[Prototype] Asset shared across clones: ${identical(fast.assets[0], strong.assets[0])}');
}
// EXPECTED:
// [Prototype] Base template id=1 blocks=2 assets=1
// [Prototype] Clone A id=100 owner=alice blocks=2 sharedAssets=true
// [Prototype] Clone B id=101 owner=bob comments=1
// [Prototype] Distinct clone ids: true
// [Prototype] Partial failure: Bad state: copy failed mid-clone (source untouched blocks=2)
// [Prototype] Asset shared across clones: true
