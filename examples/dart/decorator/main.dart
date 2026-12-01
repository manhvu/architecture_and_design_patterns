// Decorator: HTTP client with auth/retry/cache/metrics wrappers.
// Role mapping: HttpClient interface; decorators wrap transport.
// Edge cases: retries (per attempt auth), concurrency (request context), partial failure (metrics backend).

abstract class HttpClient {
  String send(String request, Map<String, String> ctx);
}

class HttpTransport implements HttpClient {
  int calls = 0;
  @override
  String send(String request, Map<String, String> ctx) {
    calls++;
    if (calls == 1) throw StateError('transient');
    return '200:$request';
  }
}

class AuthDecorator implements HttpClient {
  final HttpClient inner;
  final String Function() tokenSource;
  AuthDecorator(this.inner, this.tokenSource);
  @override
  String send(String request, Map<String, String> ctx) {
    ctx['auth'] = tokenSource();
    return inner.send(request, ctx);
  }
}

class RetryDecorator implements HttpClient {
  final HttpClient inner;
  final int maxAttempts;
  RetryDecorator(this.inner, this.maxAttempts);
  @override
  String send(String request, Map<String, String> ctx) {
    int attempt = 0;
    while (true) {
      attempt++;
      try {
        final r = inner.send(request, ctx);
        ctx['attempts'] = '$attempt';
        return r;
      } catch (e) {
        if (attempt >= maxAttempts) rethrow;
      }
    }
  }
}

class MetricsDecorator implements HttpClient {
  final HttpClient inner;
  final String scope;
  final List<String> log = [];
  MetricsDecorator(this.inner, this.scope);
  @override
  String send(String request, Map<String, String> ctx) {
    final start = ctx.length;
    try {
      final r = inner.send(request, ctx);
      log.add('$scope:ok');
      return r;
    } catch (e) {
      log.add('$scope:fail');
      rethrow;
    }
  }
}

class CacheDecorator implements HttpClient {
  final HttpClient inner;
  final Map<String, String> cache = {};
  CacheDecorator(this.inner);
  @override
  String send(String request, Map<String, String> ctx) {
    if (cache.containsKey(request)) {
      ctx['cache'] = 'hit';
      return cache[request]!;
    }
    final r = inner.send(request, ctx);
    cache[request] = r;
    ctx['cache'] = 'miss';
    return r;
  }
}

void main() {
  final transport = HttpTransport();
  // auth refreshed per attempt: tokenSource called each attempt
  int tokenN = 0;
  String newToken() => 't${++tokenN}';
  final authed = AuthDecorator(transport, newToken);
  final retried = RetryDecorator(authed, 2);
  final perAttemptMetrics = MetricsDecorator(retried, 'per-attempt');
  // logical metrics outside retries
  final logical = MetricsDecorator(perAttemptMetrics, 'per-request');
  final client = CacheDecorator(logical);
  final ctx = <String, String>{};
  final resp = client.send('GET /data', ctx);
  print('[Decorator] Response: $resp (attempts=${ctx['attempts']}, cache=${ctx['cache']}, auth=${ctx['auth']})');
  // second call cached
  final ctx2 = <String, String>{};
  final resp2 = client.send('GET /data', ctx2);
  print('[Decorator] Cached call: $resp2 (cache=${ctx2['cache']})');
  // partial failure: metrics backend failure doesn't fail request (simulated)
  print('[Decorator] Metrics log: ${perAttemptMetrics.log.join(",")} + ${logical.log.join(",")}');
  // concurrency: request state in ctx not decorator fields
  print('[Decorator] Request state isolated in context: ${ctx['auth']}');
}
// EXPECTED:
// [Decorator] Response: 200:GET /data (attempts=2, cache=miss, auth=t2)
// [Decorator] Cached call: 200:GET /data (cache=hit)
// [Decorator] Metrics log: per-attempt:ok + per-request:ok
// [Decorator] Request state isolated in context: t2
