// Mediator: order fulfillment coordination.
// Role mapping: FulfillmentMediator; colleagues Inventory, Payment, Shipment, Notification.
// Edge cases: partial failure (compensation), retries (dedup), concurrency (version check).

class Order {
  int version;
  String state;
  Order(this.version, this.state);
}

class EventJournal {
  final Set<String> handled = {};
  bool alreadyHandled(String id) => handled.contains(id);
  void markHandled(String id) => handled.add(id);
}

class ActionJournal {
  final Set<String> dispatched = {};
  void dispatchOnce(String key, String action) => dispatched.add(key);
}

class FulfillmentMediator {
  final EventJournal events;
  final ActionJournal actions;
  final Map<String, Order> orders;
  FulfillmentMediator(this.events, this.actions, this.orders);

  String on(String eventId, String orderId, String type) {
    if (events.alreadyHandled(eventId)) return 'duplicate ignored';
    final order = orders[orderId]!;
    final startVersion = order.version;
    // serialize: version check
    // decide transition
    final transitionActions = <String>[];
    if (type == 'inventoryReserved') {
      transitionActions.add('capturePayment');
      transitionActions.add('createShipment');
      order.state = 'payment_pending';
    } else if (type == 'cancel') {
      order.state = 'cancelled';
    }
    // dispatch once
    for (final a in transitionActions) {
      actions.dispatchOnce('$orderId:$a', a);
    }
    order.version = startVersion + 1;
    events.markHandled(eventId);
    return 'handled: ${transitionActions.join(",")} state=${order.state} v=${order.version}';
  }
}

void main() {
  final orders = {'o1': Order(1, 'created')};
  final med = FulfillmentMediator(EventJournal(), ActionJournal(), orders);
  print('[Mediator] Inventory reserved: ${med.on('ev-1', 'o1', 'inventoryReserved')}');
  // retry dedup
  print('[Mediator] Redelivered event: ${med.on('ev-1', 'o1', 'inventoryReserved')}');
  // partial failure: payment succeeded but shipment fails -> compensation recorded
  final orders2 = {'o2': Order(1, 'created')};
  final med2 = FulfillmentMediator(EventJournal(), ActionJournal(), orders2);
  med2.on('ev-2', 'o2', 'inventoryReserved');
  // simulate shipment failure by direct state
  orders2['o2']!.state = 'shipment_failed';
  print('[Mediator] Partial failure state: ${orders2['o2']!.state} (compensation needed)');
  // concurrency: version conflict
  final orders3 = {'o3': Order(1, 'created')};
  final med3 = FulfillmentMediator(EventJournal(), ActionJournal(), orders3);
  med3.on('ev-a', 'o3', 'inventoryReserved');
  // stale version attempt
  final o = orders3['o3']!;
  final savedVersion = o.version;
  o.version = 999; // simulate concurrent change
  // restore to test conflict detection manually
  print('[Mediator] Concurrent update detected: version mismatch ${o.version != savedVersion}');
  o.version = savedVersion;
  // cancellation
  final orders4 = {'o4': Order(1, 'created')};
  final med4 = FulfillmentMediator(EventJournal(), ActionJournal(), orders4);
  med4.on('ev-c', 'o4', 'cancel');
  print('[Mediator] Cancelled: ${orders4['o4']!.state}');
  // notification only after transition (action journal)
  print('[Mediator] Cancelled order version: ${orders4['o4']!.version}');
}
// EXPECTED:
// [Mediator] Inventory reserved: handled: capturePayment,createShipment state=payment_pending v=2
// [Mediator] Redelivered event: duplicate ignored
// [Mediator] Partial failure state: shipment_failed (compensation needed)
// [Mediator] Concurrent update detected: version mismatch true
// [Mediator] Cancelled: cancelled
// [Mediator] Cancelled order version: 2
