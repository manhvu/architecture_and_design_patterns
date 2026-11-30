// Context (Order) delegates to Strategy (PayMethod).
// Concrete strategies: CardPay, CashPay.
abstract class PayMethod {
  String pay(int amount);
}

class CardPay implements PayMethod {
  @override
  String pay(int amount) =>
      '[Strategy] Paying \$$amount by card (gateway approved)';
}

class CashPay implements PayMethod {
  @override
  String pay(int amount) => '[Strategy] Paying \$$amount by cash (drawer opened)';
}

class Order {
  final PayMethod method;
  Order(this.method);
  void checkout(int amount) => print(method.pay(amount));
}

void main() {
  Order(CardPay()).checkout(100);
  Order(CashPay()).checkout(100);
}
