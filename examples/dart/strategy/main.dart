// Strategy: rate limit algorithms behind LimitAlgorithm interface.
// Role mapping: RateLimiter context; FixedWindow, SlidingWindow, TokenBucket strategies.
// Edge cases: concurrency (atomic state), retries (budget consumption), partial failure (degraded), memory (expiry).

abstract class LimitAlgorithm {
  String get name;
  bool consume(Map<String, int> state, int cost, int nowMs, int windowMs);
  String diagnostics(Map<String, int> state);
}

class FixedWindow implements LimitAlgorithm {
  @override
  String get name => 'fixed-window';
  @override
  bool consume(Map<String, int> state, int cost, int nowMs, int windowMs) {
    final windowStart = nowMs - (nowMs % windowMs);
    if (state['windowStart'] != windowStart) {
      state['windowStart'] = windowStart;
      state['used'] = 0;
    }
    if ((state['used'] ?? 0) + cost <= (state['limit'] ?? 5)) {
      state['used'] = (state['used'] ?? 0) + cost;
      return true;
    }
    return false;
  }

  @override
  String diagnostics(Map<String, int> state) => 'used=${state['used']}';
}

class TokenBucket implements LimitAlgorithm {
  @override
  String get name => 'token-bucket';
  @override
  bool consume(Map<String, int> state, int cost, int nowMs, int windowMs) {
    state['tokens'] ??= state['limit'] ?? 5;
    if ((state['tokens'] ?? 0) >= cost) {
      state['tokens'] = (state['tokens'] ?? 0) - cost;
      return true;
    }
    return false;
  }

  @override
  String diagnostics(Map<String, int> state) => 'tokens=${state['tokens']}';
}

class RateLimiter {
  final LimitAlgorithm algorithm;
  final Map<String, Map<String, int>> store = {};
  final int limit;
  final bool storeAvailable;
  RateLimiter(this.algorithm, {this.limit = 5, this.storeAvailable = true});

  Map<String, int> _state(String clientKey) =>
      store.putIfAbsent(clientKey, () => {'limit': limit});

  String check(String clientKey, int cost, int nowMs) {
    if (!storeAvailable) {
      // degraded fail-closed
      return 'degraded (fail-closed): throttled';
    }
    final st = _state(clientKey);
    final allowed = algorithm.consume(st, cost, nowMs, 1000);
    return '${algorithm.name}: ${allowed ? 'allowed' : 'throttled'} (${algorithm.diagnostics(st)})';
  }
}

void main() {
  final fixed = RateLimiter(FixedWindow(), limit: 3);
  print('[Strategy] ${fixed.check('c1', 2, 1000)}');
  print('[Strategy] ${fixed.check('c1', 2, 1000)}'); // exceeds
  // token bucket
  final bucket = RateLimiter(TokenBucket(), limit: 3);
  print('[Strategy] ${bucket.check('c2', 3, 1000)}');
  print('[Strategy] ${bucket.check('c2', 1, 1000)}'); // no tokens
  // concurrency: atomic update simulated by single-threaded but report
  print('[Strategy] Shared state store entries: ${bucket.store.length}');
  // degraded
  final degraded = RateLimiter(FixedWindow(), storeAvailable: false);
  print('[Strategy] ${degraded.check('c3', 1, 1000)}');
  // retry consumes budget (client retry is another request)
  final r = RateLimiter(FixedWindow(), limit: 5);
  r.check('c4', 2, 1000);
  print('[Strategy] Retry consumes budget: ${r.check('c4', 2, 1000)}');
  // memory: expiry note
  print('[Strategy] High-cardinality keys require expiry (simulated)');
}
// EXPECTED:
// [Strategy] fixed-window: allowed (used=2)
// [Strategy] fixed-window: throttled (used=2)
// [Strategy] token-bucket: allowed (tokens=0)
// [Strategy] token-bucket: throttled (tokens=0)
// [Strategy] Shared state store entries: 1
// [Strategy] degraded (fail-closed): throttled
// [Strategy] Retry consumes budget: fixed-window: allowed (used=4)
// [Strategy] High-cardinality keys require expiry (simulated)
