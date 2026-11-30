// Subject = Order (holds subscribers, broadcasts). Observers = Email, Sms.
abstract class Observer {
  void update(String status);
}

class Email implements Observer {
  @override
  void update(String status) => print('[Observer] Email notified: $status');
}

class Sms implements Observer {
  @override
  void update(String status) => print('[Observer] SMS notified: $status');
}

class Order {
  final List<Observer> _observers = [];
  void subscribe(Observer o) => _observers.add(o);
  // Subject: one status change reaches every subscriber.
  void setStatus(String status) {
    print('[Observer] Order #42 $status');
    for (final o in _observers) {
      o.update('Order #42 $status');
    }
  }
}

void main() {
  final order = Order()
    ..subscribe(Email())
    ..subscribe(Sms());
  order.setStatus('shipped');
}
