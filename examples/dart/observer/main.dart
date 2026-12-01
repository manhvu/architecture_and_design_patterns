// Observer: telemetry subject publishing to observers.
// Role mapping: TelemetrySubject; AlertObserver, IndexObserver; EventEnvelope.
// Edge cases: ordering (per-equipment sequence), retries (dedup), partial failure (isolation), memory (bounded queue).

class EventEnvelope {
  final String equipmentId;
  final int seq;
  final String eventId;
  final double temp;
  EventEnvelope(this.equipmentId, this.seq, this.eventId, this.temp);
}

class Observer {
  final String name;
  final List<String> received = [];
  final bool fail;
  Observer(this.name, {this.fail = false});
  bool handle(EventEnvelope e) {
    if (fail) return false;
    received.add('${name}:${e.equipmentId}#${e.seq}');
    return true;
  }
}

class Subscription {
  final Observer observer;
  final List<EventEnvelope> queue = [];
  final int capacity;
  final Map<String, int> checkpoints = {};
  final List<EventEnvelope> deadLetter = [];
  Subscription(this.observer, {this.capacity = 2});
  void enqueue(EventEnvelope e) {
    if (queue.length >= capacity) {
      // discard oldest or backpressure; here drop oldest
      queue.removeAt(0);
    }
    queue.add(e);
  }
  void dispatch() {
    final batch = List<EventEnvelope>.from(queue);
    queue.clear();
    for (final e in batch) {
      final cp = checkpoints[e.equipmentId] ?? 0;
      if (e.seq <= cp) continue; // dedup
      final ok = observer.handle(e);
      if (ok) {
        checkpoints[e.equipmentId] = e.seq;
      } else {
        deadLetter.add(e);
      }
    }
  }
}

class TelemetrySubject {
  final Map<String, int> seqs = {};
  final List<Subscription> subs;
  TelemetrySubject(this.subs);
  EventEnvelope publish(String equipmentId, double temp) {
    final seq = (seqs[equipmentId] ?? 0) + 1;
    seqs[equipmentId] = seq;
    final ev = EventEnvelope(equipmentId, seq, 'ev-$equipmentId-$seq', temp);
    for (final s in subs) s.enqueue(ev);
    return ev;
  }
  void dispatchAll() {
    for (final s in subs) s.dispatch();
  }
}

void main() {
  final alertObs = Observer('alert');
  final indexObs = Observer('index', fail: true); // failing observer
  final subs = [Subscription(alertObs, capacity: 2), Subscription(indexObs, capacity: 2)];
  final subject = TelemetrySubject(subs);
  subject.publish('eq-1', 70.0);
  subject.publish('eq-1', 72.0);
  subject.publish('eq-2', 65.0);
  subject.dispatchAll();
  print('[Observer] Alert received: ${alertObs.received.join(", ")}');
  print('[Observer] Indexer dead-lettered: ${subs[1].deadLetter.length} (isolated failure)');
  // retry dedup: re-dispatch same events ignored by checkpoint
  subs[0].dispatch();
  print('[Observer] Re-dispatch did not duplicate: ${alertObs.received.length}');
  // memory: bounded queue
  final bigSub = Subscription(Observer('slow'), capacity: 2);
  for (var i = 0; i < 5; i++) bigSub.enqueue(EventEnvelope('eq', i + 1, 'e$i', 1.0));
  print('[Observer] Bounded queue size: ${bigSub.queue.length} (capacity 2)');
  // per-equipment sequence
  print('[Observer] Last seq eq-1: ${subject.seqs['eq-1']} eq-2: ${subject.seqs['eq-2']}');
  // event fact immutable
  final ev = subject.publish('eq-3', 80.0);
  print('[Observer] Published immutable event: ${ev.eventId} seq=${ev.seq}');
}
// EXPECTED:
// [Observer] Alert received: alert:eq-1#2, alert:eq-2#1
// [Observer] Indexer dead-lettered: 2 (isolated failure)
// [Observer] Re-dispatch did not duplicate: 2
// [Observer] Bounded queue size: 2 (capacity 2)
// [Observer] Last seq eq-1: 2 eq-2: 1
// [Observer] Published immutable event: ev-eq-3-1 seq=1
