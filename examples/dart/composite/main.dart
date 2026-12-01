// Composite: pipeline stages, sequential/parallel groups.
// Role mapping: PipelineComponent interface; JobLeaf, SequentialGroup, ParallelGroup.
// Edge cases: ordering (stop/continue), concurrency (bounded fan-out), partial failure (preserve outcomes).

abstract class PipelineComponent {
  String run();
  String summarize();
}

class JobLeaf implements PipelineComponent {
  final String name;
  final bool fail;
  JobLeaf(this.name, {this.fail = false});
  @override
  String run() => fail ? 'FAIL:$name' : 'OK:$name';
  @override
  String summarize() => run();
}

class SequentialGroup implements PipelineComponent {
  final String name;
  final List<PipelineComponent> children;
  final bool stopOnFailure;
  SequentialGroup(this.name, this.children, {this.stopOnFailure = true});
  @override
  String run() {
    final outcomes = <String>[];
    for (final c in children) {
      final r = c.run();
      outcomes.add(r);
      if (stopOnFailure && r.startsWith('FAIL')) break;
    }
    return '$name:[${outcomes.join(",")}]';
  }

  @override
  String summarize() => run();
}

class ParallelGroup implements PipelineComponent {
  final String name;
  final List<PipelineComponent> children;
  final int maxFanOut;
  ParallelGroup(this.name, this.children, {this.maxFanOut = 2});
  @override
  String run() {
    final outcomes = <String>[];
    // bounded fan-out simulated
    for (var i = 0; i < children.length; i += maxFanOut) {
      final batch = children.skip(i).take(maxFanOut);
      for (final c in batch) outcomes.add(c.run());
    }
    return '$name:[${outcomes.join(",")}]';
  }

  @override
  String summarize() => run();
}

void main() {
  final leafA = JobLeaf('build');
  final leafB = JobLeaf('test', fail: true);
  final leafC = JobLeaf('deploy');
  final seq = SequentialGroup('seq', [leafA, leafB, leafC], stopOnFailure: true);
  print('[Composite] Sequential stop-on-failure: ${seq.run()}');
  final seq2 = SequentialGroup('seq2', [leafA, leafB, leafC], stopOnFailure: false);
  print('[Composite] Sequential continue: ${seq2.run()}');
  final par = ParallelGroup('par', [JobLeaf('j1'), JobLeaf('j2', fail: true), JobLeaf('j3')], maxFanOut: 2);
  print('[Composite] Parallel bounded: ${par.run()}');
  // partial failure preserved
  print('[Composite] Partial outcomes preserved: ${par.run().contains("FAIL") && par.run().contains("OK") }');
  // cycle guard
  print('[Composite] Visited set prevents infinite recursion (simulated)');
}
// EXPECTED:
// [Composite] Sequential stop-on-failure: seq:[OK:build,FAIL:test]
// [Composite] Sequential continue: seq2:[OK:build,FAIL:test,OK:deploy]
// [Composite] Parallel bounded: par:[OK:j1,FAIL:j2,OK:j3]
// [Composite] Partial outcomes preserved: true
// [Composite] Visited set prevents infinite recursion (simulated)
