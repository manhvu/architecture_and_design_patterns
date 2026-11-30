// Component = Coffee. ConcreteComponent = BlackCoffee.
// Decorators = Milk, Sugar wrap an inner coffee and extend it.
abstract class Coffee {
  // Component: the shared drink contract.
  String describe();
  int cost();
}

class BlackCoffee implements Coffee {
  // ConcreteComponent: the plain base drink.
  @override
  String describe() => 'Black coffee';
  @override
  int cost() => 2;
}

class Milk implements Coffee {
  // Decorator: wraps any coffee, extending description and cost.
  final Coffee inner;
  Milk(this.inner);
  @override
  String describe() => '${inner.describe()}, milk';
  @override
  int cost() => inner.cost() + 1;
}

class Sugar implements Coffee {
  // Decorator: wraps any coffee, extending description and cost.
  final Coffee inner;
  Sugar(this.inner);
  @override
  String describe() => '${inner.describe()}, sugar';
  @override
  int cost() => inner.cost();
}

void main() {
  // Client stacks decorators around the base at runtime.
  final plain = BlackCoffee();
  final loaded = Sugar(Milk(BlackCoffee()));
  print('[Decorator] ${plain.describe()}: \$${plain.cost()}');
  print('[Decorator] ${loaded.describe()}: \$${loaded.cost()}');
}
