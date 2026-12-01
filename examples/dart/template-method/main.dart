// Template Method: sync framework with checkpoint safety.
// Role mapping: SyncTemplate base; ConnectorSync subclass.
// Edge cases: partial failure (checkpoint after durable load), retries (idempotent merge), ordering (hooks fixed).

abstract class SyncTemplate {
  final List<String> log = [];
  Future<void> runSync() async {
    log.add('acquireResources');
    try {
      final checkpoint = loadCheckpoint();
      log.add('checkpoint=$checkpoint');
      final batch = extract(checkpoint);
      log.add('extracted=${batch.length}');
      final prepared = transform(batch);
      log.add('transformed=${prepared.length}');
      final receipt = loadIdempotently(prepared, checkpoint);
      log.add('loaded receipt=${receipt}');
      advanceCheckpoint(receipt);
      log.add('checkpointAdvanced');
      finalizeSuccess(receipt);
      log.add('finalized');
    } finally {
      releaseResources();
      log.add('released');
    }
  }

  int loadCheckpoint() => 0;
  List<String> extract(int checkpoint) => ['r1', 'r2'];
  List<String> transform(List<String> batch) => batch; // optional hook default
  String loadIdempotently(List<String> prepared, int checkpoint) => 'receipt-${prepared.length}';
  void advanceCheckpoint(String receipt) {}
  void finalizeSuccess(String receipt) {}
  void releaseResources() {}
}

class ConnectorSync extends SyncTemplate {
  bool loadFails = false;
  @override
  List<String> extract(int checkpoint) => ['r1', 'r2', 'r3'];
  @override
  List<String> transform(List<String> batch) => batch.map((s) => s.toUpperCase()).toList();
  @override
  String loadIdempotently(List<String> prepared, int checkpoint) {
    if (loadFails) throw StateError('load failed');
    return 'receipt-${prepared.length}';
  }

  @override
  void advanceCheckpoint(String receipt) {
    // only after confirmed load
  }
}

Future<void> main() async {
  final sync = ConnectorSync();
  await sync.runSync();
  print('[TemplateMethod] Run log: ${sync.log.join(" -> ")}');
  // partial failure: checkpoint not advanced on load failure
  final sync2 = ConnectorSync()..loadFails = true;
  try {
    await sync2.runSync();
  } catch (e) {
    print('[TemplateMethod] Load failure: $e (checkpoint not advanced)');
  }
  print('[TemplateMethod] Failure log: ${sync2.log.join(" -> ")}');
  // retry idempotent merge keys (simulated)
  print('[TemplateMethod] Retry uses idempotent merge keys (simulated)');
  // ordering: transform hook fixed point
  print('[TemplateMethod] Transform applied before load: ${sync.log.contains('transformed=3')}');
  // cleanup guaranteed
  print('[TemplateMethod] Resources released: ${sync.log.last == 'released'}');
}
// EXPECTED:
// [TemplateMethod] Run log: acquireResources -> checkpoint=0 -> extracted=3 -> transformed=3 -> loaded receipt=receipt-3 -> checkpointAdvanced -> finalized -> released
// [TemplateMethod] Load failure: Bad state: load failed (checkpoint not advanced)
// [TemplateMethod] Failure log: acquireResources -> checkpoint=0 -> extracted=3 -> transformed=3 -> released
// [TemplateMethod] Retry uses idempotent merge keys (simulated)
// [TemplateMethod] Transform applied before load: true
// [TemplateMethod] Resources released: true
