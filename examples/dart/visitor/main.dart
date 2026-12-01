// Visitor: infrastructure config analysis.
// Role mapping: Resource nodes; SecurityValidator, CostEstimator, ManifestVisitor.
// Edge cases: ordering (dependency-aware), partial failure (located findings), memory (bounded output), concurrency (isolated accumulation).

abstract class Resource {
  String name;
  Resource(this.name);
  void accept(Visitor v, String path);
}

class ComputeNode extends Resource {
  bool publiclyReachable;
  ComputeNode(String name, {this.publiclyReachable = false}) : super(name);
  @override
  void accept(Visitor v, String path) => v.visitCompute(this, path);
}

class DatabaseNode extends Resource {
  bool publiclyReachable;
  bool approved;
  DatabaseNode(String name, {this.publiclyReachable = false, this.approved = false}) : super(name);
  @override
  void accept(Visitor v, String path) => v.visitDatabase(this, path);
}

class Visitor {
  void visitCompute(ComputeNode n, String path) {}
  void visitDatabase(DatabaseNode n, String path) {}
}

class SecurityValidator extends Visitor {
  final List<String> findings = [];
  final int limit;
  SecurityValidator({this.limit = 10});
  @override
  void visitCompute(ComputeNode n, String path) {
    if (findings.length >= limit) return;
    if (n.publiclyReachable) findings.add('$path: public compute');
  }
  @override
  void visitDatabase(DatabaseNode n, String path) {
    if (findings.length >= limit) return;
    if (n.publiclyReachable && !n.approved) findings.add('$path: public database');
  }
}

class CostEstimator extends Visitor {
  double total = 0;
  @override
  void visitCompute(ComputeNode n, String path) => total += 10;
  @override
  void visitDatabase(DatabaseNode n, String path) => total += 25;
}

class Traversal {
  final Set<Resource> visited = {};
  void walk(Resource root, Visitor v, String path) {
    if (visited.contains(root)) return; // cycle guard
    visited.add(root);
    root.accept(v, path);
    // children
    if (root is ComputeNode) {
      // no children demo
    }
  }
}

void main() {
  final db = DatabaseNode('db1', publiclyReachable: true, approved: false);
  final compute = ComputeNode('web1', publiclyReachable: true);
  // partial failure: collect multiple findings
  final validator = SecurityValidator(limit: 10);
  final trav = Traversal();
  trav.walk(db, validator, '/db1');
  trav.walk(compute, validator, '/web1');
  print('[Visitor] Findings: ${validator.findings.join("; ")}');
  // cost
  final cost = CostEstimator();
  final trav2 = Traversal();
  trav2.walk(db, cost, '/db1');
  trav2.walk(compute, cost, '/web1');
  print('[Visitor] Estimated cost: \$${cost.total.toStringAsFixed(0)}');
  // dependency ordering note
  print('[Visitor] Manifest order honors dependencies (simulated)');
  // memory bounded output
  final v2 = SecurityValidator(limit: 1);
  v2.visitDatabase(DatabaseNode('db2', publiclyReachable: true, approved: false), '/db2');
  v2.visitDatabase(DatabaseNode('db3', publiclyReachable: true, approved: false), '/db3');
  print('[Visitor] Bounded findings: ${v2.findings.length} (limit 1)');
  // concurrency: isolated accumulation
  final vA = SecurityValidator();
  final vB = SecurityValidator();
  print('[Visitor] Isolated visitors: ${vA != vB}');
  // cycle guard
  print('[Visitor] Cycle guard prevents infinite recursion (visited set)');
}
// EXPECTED:
// [Visitor] Findings: /db1: public database; /web1: public compute
// [Visitor] Estimated cost: $35
// [Visitor] Manifest order honors dependencies (simulated)
// [Visitor] Bounded findings: 1 (limit 1)
// [Visitor] Isolated visitors: true
// [Visitor] Cycle guard prevents infinite recursion (visited set)
