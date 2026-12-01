// Interpreter: restricted fraud rules language.
// Role mapping: AST expressions (And/Or/Compare/In); RuleEngine; EvaluationContext.
// Edge cases: concurrency (immutable trees), memory (depth/node limits), partial failure (unknown).

abstract class Expr {
  const Expr();
  Object? eval(EvaluationContext ctx);
}

class AndExpr extends Expr {
  final Expr left, right;
  const AndExpr(this.left, this.right);
  @override
  Object? eval(EvaluationContext ctx) {
    final l = left.eval(ctx);
    if (l == false) return false;
    final r = right.eval(ctx);
    if (l == null || r == null) return null;
    return l == true && r == true;
  }
}

class OrExpr extends Expr {
  final Expr left, right;
  const OrExpr(this.left, this.right);
  @override
  Object? eval(EvaluationContext ctx) {
    final l = left.eval(ctx);
    if (l == true) return true;
    final r = right.eval(ctx);
    if (l == null || r == null) {
      if (r == true) return true;
      return null;
    }
    return r == true;
  }
}

class CompareExpr extends Expr {
  final String field;
  final String op;
  final Object value;
  const CompareExpr(this.field, this.op, this.value);
  @override
  Object? eval(EvaluationContext ctx) {
    final v = ctx.get(field);
    if (v == null) return null;
    if (op == '>') return (v as num) > (value as num);
    if (op == '<') return (v as num) < (value as num);
    if (op == '==') return v == value;
    return null;
  }
}

class InExpr extends Expr {
  final String field;
  final List<Object> values;
  const InExpr(this.field, this.values);
  @override
  Object? eval(EvaluationContext ctx) {
    final v = ctx.get(field);
    if (v == null) return null;
    return values.contains(v);
  }
}

class EvaluationContext {
  final Map<String, Object?> values;
  EvaluationContext(this.values);
  Object? get(String field) => values[field];
}

class RuleCache {
  final Map<String, Expr> _cache = {};
  final int maxNodes;
  RuleCache({this.maxNodes = 10});
  Expr getOrParse(String ruleId, String text, Expr Function() parser) {
    if (_cache.containsKey(ruleId)) return _cache[ruleId]!;
    final expr = parser();
    final nodes = countNodes(expr);
    if (nodes > maxNodes) throw StateError('expression too large ($nodes nodes)');
    _cache[ruleId] = expr;
    return expr;
  }

  int countNodes(Expr e) {
    if (e is AndExpr || e is OrExpr) {
      return 1 + countNodes((e as dynamic).left as Expr) + countNodes((e as dynamic).right as Expr);
    }
    return 1;
  }

  int get size => _cache.length;
}

String threeValued(Object? r) => r == null ? 'unknown' : (r == true ? 'true' : 'false');

void main() {
  final cache = RuleCache(maxNodes: 10);
  final expr = cache.getOrParse('r1', 'amount > 100 and country in allowed', () =>
      AndExpr(CompareExpr('amount', '>', 100), InExpr('country', ['US', 'CA'])));
  final ctx = EvaluationContext({'amount': 150, 'country': 'US'});
  print('[Interpreter] Rule r1: ${threeValued(expr.eval(ctx))}');
  // unknown -> partial failure
  final ctx2 = EvaluationContext({'amount': 150}); // country missing
  print('[Interpreter] Missing country: ${threeValued(expr.eval(ctx2))}');
  // short-circuit
  final ctx3 = EvaluationContext({'amount': 50, 'country': 'US'});
  print('[Interpreter] Short-circuit false: ${threeValued(expr.eval(ctx3))}');
  // caching
  final expr2 = cache.getOrParse('r1', 'amount > 100 and country in allowed', () => throw StateError('should not parse'));
  print('[Interpreter] Cache hit returns same tree: ${identical(expr, expr2)} (cache size ${cache.size})');
  // depth/node limit
  try {
    // build wide expression
    Expr wide = CompareExpr('amount', '>', 1);
    for (var i = 0; i < 12; i++) wide = AndExpr(wide, CompareExpr('amount', '>', 1));
    cache.getOrParse('r2', 'wide', () => wide);
  } catch (e) {
    print('[Interpreter] Node limit enforced: $e');
  }
  // immutable tree shared across contexts (concurrency)
  final t1 = expr.eval(EvaluationContext({'amount': 200, 'country': 'CA'}));
  final t2 = expr.eval(EvaluationContext({'amount': 10, 'country': 'US'}));
  print('[Interpreter] Shared tree, isolated contexts: ${threeValued(t1)}, ${threeValued(t2)}');
}
// EXPECTED:
// [Interpreter] Rule r1: true
// [Interpreter] Missing country: unknown
// [Interpreter] Short-circuit false: false
// [Interpreter] Cache hit returns same tree: true (cache size 1)
// [Interpreter] Node limit enforced: Bad state: expression too large (25 nodes)
// [Interpreter] Shared tree, isolated contexts: true, false
