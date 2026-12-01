// Builder assembles immutable pipeline definitions with validation.
// Director optional; PipelineBuilder collects stages.
// Edge cases: ordering (topological), concurrency (isolated state), partial failure (no remote side effects).

class Stage {
  final String name;
  final List<String> requires;
  Stage(this.name, [this.requires = const []]);
}

class PipelineDefinition {
  final List<String> ordered;
  final Map<String, String> defaults;
  PipelineDefinition(this.ordered, this.defaults);
  String describe() => 'stages=${ordered.join("->")} defaults=${defaults}';
}

class PipelineBuilder {
  final Map<String, String> defaults;
  final List<Stage> _stages = [];
  bool _built = false;

  PipelineBuilder(this.defaults);

  void checkout(String repo) => _add(Stage('checkout'));
  void cache(List<String> lockfiles) => _add(Stage('cache', ['checkout']));
  void tests(List<String> targets) => _add(Stage('tests', ['checkout']));
  void approval(String role) => _add(Stage('approval', ['tests']));
  void deploy(String cluster) => _add(Stage('deploy', ['tests', 'approval']));

  void _add(Stage s) {
    if (_built) throw StateError('builder already built');
    _stages.add(s);
  }

  PipelineDefinition build() {
    if (_built) throw StateError('builder already built');
    // topological order
    final byName = {for (var s in _stages) s.name: s};
    final visited = <String>{};
    final result = <String>[];
    void visit(String name) {
      if (visited.contains(name)) return;
      final s = byName[name];
      if (s == null) throw StateError('missing predecessor for $name');
      for (final r in s.requires) visit(r);
      visited.add(name);
      result.add(name);
    }

    for (final s in _stages) visit(s.name);
    _built = true;
    return PipelineDefinition(result, Map.from(defaults));
  }
}

void main() {
  final b = PipelineBuilder({'env': 'staging'});
  // caller adds deploy first
  b.deploy('cluster-a');
  b.checkout('repo');
  b.tests(['unit']);
  b.approval('lead');
  final def = b.build();
  print('[Builder] ${def.describe()}');
  // partial failure: build again fails
  try {
    b.build();
  } catch (e) {
    print('[Builder] Rebuild rejected: $e');
  }
  // missing predecessor
  final b2 = PipelineBuilder({});
  b2.deploy('c');
  try {
    b2.build();
  } catch (e) {
    print('[Builder] Missing predecessor: $e');
  }
  // isolated state across requests
  final b3 = PipelineBuilder({'env': 'prod'});
  b3.checkout('repo');
  print('[Builder] Isolated builder defaults: ${b3.build().defaults}');
  // no remote side effects: build only
  print('[Builder] Build performed no network calls');
}
// EXPECTED:
// [Builder] stages=checkout->tests->approval->deploy defaults={env: staging}
// [Builder] Rebuild rejected: Bad state: builder already built
// [Builder] Missing predecessor: Bad state: missing predecessor for tests
// [Builder] Isolated builder defaults: {env: prod}
// [Builder] Build performed no network calls
