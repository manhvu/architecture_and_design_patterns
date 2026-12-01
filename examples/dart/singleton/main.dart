// Singleton: one process-wide rate-limit registry.
// Role mapping: RateLimitRegistry.initializeOnce; Router uses registry.
// Edge cases: concurrency (single init), memory (eviction), partial failure (init fails).

class Clock {
  int nowMs() => 1000;
}

class Bucket {
  int tokens;
  Bucket(this.tokens);
}

class RateLimitRegistry {
  static RateLimitRegistry? _instance;
  static bool _initializing = false;
  final Clock clock;
  final Map<String, Bucket> _buckets = {};
  final int capacity;
  bool ready = false;

  RateLimitRegistry._(this.clock, this.capacity);

  static RateLimitRegistry initializeOnce({required Clock clock, required bool snapshotOk, required int capacity}) {
    if (_instance != null) return _instance!;
    if (_initializing) throw StateError('concurrent init');
    _initializing = true;
    try {
      if (!snapshotOk) throw StateError('snapshot load failed');
      final r = RateLimitRegistry._(clock, capacity);
      r.ready = true;
      _instance = r;
      return r;
    } finally {
      _initializing = false;
    }
  }

  static RateLimitRegistry get instance {
    if (_instance == null) throw StateError('not initialized');
    return _instance!;
  }

  bool take(String clientKey, int cost) {
    final b = _buckets.putIfAbsent(clientKey, () => Bucket(capacity));
    if (b.tokens >= cost) {
      b.tokens -= cost;
      _evictIfNeeded();
      return true;
    }
    return false;
  }

  void _evictIfNeeded() {
    if (_buckets.length > capacity) {
      _buckets.remove(_buckets.keys.first);
    }
  }

  int get bucketCount => _buckets.length;
}

void main() {
  // partial failure: init fails first time
  try {
    RateLimitRegistry.initializeOnce(clock: Clock(), snapshotOk: false, capacity: 2);
  } catch (e) {
    print('[Singleton] Partial init failure: $e (no instance published)');
  }
  // successful init
  final reg = RateLimitRegistry.initializeOnce(clock: Clock(), snapshotOk: true, capacity: 2);
  print('[Singleton] Initialized: ${reg.ready} ${identical(reg, RateLimitRegistry.instance)}');
  // concurrency: second init returns same
  final reg2 = RateLimitRegistry.initializeOnce(clock: Clock(), snapshotOk: true, capacity: 2);
  print('[Singleton] Concurrent init returns same instance: ${identical(reg, reg2)}');
  // memory eviction
  reg.take('c1', 1);
  reg.take('c2', 1);
  reg.take('c3', 1); // evicts
  print('[Singleton] Bucket count bounded: ${reg.bucketCount} (capacity 2)');
  // rate decision
  print('[Singleton] Take from c1 again: ${reg.take('c1', 1)}');
}
// EXPECTED:
// [Singleton] Partial init failure: Bad state: snapshot load failed (no instance published)
// [Singleton] Initialized: true true
// [Singleton] Concurrent init returns same instance: true
// [Singleton] Bucket count bounded: 2 (capacity 2)
// [Singleton] Take from c1 again: true
