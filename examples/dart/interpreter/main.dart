// Terminal expressions: Number, Variable. Nonterminal: Add.
// Context = Map<String, int> with x = 4.
abstract class Expr {
  int eval(Map<String, int> ctx);
}

class Number implements Expr {
  final int value;
  Number(this.value);
  @override
  int eval(Map<String, int> ctx) => value;
}

class Variable implements Expr {
  final String name;
  Variable(this.name);
  @override
  int eval(Map<String, int> ctx) => ctx[name]!;
}

class Add implements Expr {
  final Expr left, right;
  Add(this.left, this.right);
  @override
  int eval(Map<String, int> ctx) => left.eval(ctx) + right.eval(ctx);
}

void main() {
  final expr = Add(Number(3), Variable('x'));
  print('[Interpreter] 3 + x = ${expr.eval({'x': 4})}');
}
