// Command: deployment requests as queued commands.
// Role mapping: Command interface; ScaleCommand, RestartCommand; Invoker/Queue; Receiver.
// Edge cases: retries (idempotency), ordering (target version), memory (batch claim).

class Command {
  final String id;
  final String type;
  final String target;
  final int targetVersion;
  final Map<String, String> auth;
  Command(this.id, this.type, this.target, this.targetVersion, this.auth);
}

class Receiver {
  final Map<String, int> versions = {};
  final List<String> actions = [];
  int currentVersion(String target) => versions[target] ?? 0;
  void apply(String cmdId, String target, int newVersion) {
    actions.add('$cmdId:$target');
    versions[target] = newVersion;
  }
}

class IdempotencyStore {
  final Set<String> completed = {};
  bool isDone(String id) => completed.contains(id);
  void mark(String id) => completed.add(id);
}

class CommandQueue {
  final List<Command> _queue = [];
  void enqueue(Command c) => _queue.add(c);
  List<Command> claimBatch(int limit) {
    final batch = _queue.take(limit).toList();
    _queue.removeRange(0, batch.length.clamp(0, _queue.length));
    return batch;
  }
}

class Worker {
  final Receiver receiver;
  final IdempotencyStore store;
  final List<String> superseded = [];
  Worker(this.receiver, this.store);
  void process(Command c) {
    if (c.targetVersion < receiver.currentVersion(c.target)) {
      superseded.add(c.id);
      return;
    }
    if (store.isDone(c.id)) return; // retry safe
    receiver.apply(c.id, c.target, c.targetVersion);
    store.mark(c.id);
  }
  void processBatch(List<Command> batch) {
    for (final c in batch) process(c);
  }
}

void main() {
  final rx = Receiver();
  final store = IdempotencyStore();
  final q = CommandQueue();
  final w = Worker(rx, store);
  q.enqueue(Command('c1', 'scale', 'svc-a', 1, {'user': 'alice'}));
  q.enqueue(Command('c2', 'restart', 'svc-a', 0, {'user': 'bob'})); // stale version
  q.enqueue(Command('c3', 'scale', 'svc-b', 1, {'user': 'carol'}));
  final batch = q.claimBatch(2);
  w.processBatch(batch);
  print('[Command] Processed batch: ${rx.actions.join(", ")}');
  print('[Command] Superseded stale: ${w.superseded.join(", ")}');
  // retry idempotency
  q.enqueue(Command('c1', 'scale', 'svc-a', 1, {'user': 'alice'}));
  final b2 = q.claimBatch(5);
  w.processBatch(b2);
  print('[Command] Retry did not double-apply: ${rx.actions.where((a) => a.startsWith('c1')).length}');
  // memory: bounded claim
  print('[Command] Queue remaining after claim: ${q.claimBatch(10).length} (bounded processing)');
  // undo as new compensating command
  q.enqueue(Command('undo-c1', 'scale', 'svc-a', 2, {'user': 'admin'}));
  w.processBatch(q.claimBatch(10));
  print('[Command] Compensating command audited: ${rx.actions.last}');
}
// EXPECTED:
// [Command] Processed batch: c1:svc-a
// [Command] Superseded stale: c2
// [Command] Retry did not double-apply: 1
// [Command] Queue remaining after claim: 0 (bounded processing)
// [Command] Compensating command audited: undo-c1:svc-a
