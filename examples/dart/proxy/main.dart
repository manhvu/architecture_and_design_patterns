// Proxy: lazy-loading document proxy with auth and single-flight.
// Role mapping: DocumentProxy implements Document; RealDocument; Loader.
// Edge cases: concurrency (single-flight), partial failure (session closed), retries (bounded).

class Document {
  String read(String field) => 'value:$field';
}

class RealDocument extends Document {
  final String key;
  RealDocument(this.key);
  @override
  String read(String field) => '$key:$field';
}

class DocumentProxy {
  final String key;
  final bool alwaysFail;
  bool sessionOpen;
  bool readAllowed;
  RealDocument? _real;
  bool _initialized = false;
  bool _failed = false;
  int _attempts = 0;
  DocumentProxy(this.key, {this.sessionOpen = true, this.readAllowed = true, this.alwaysFail = false});

  String read(String field) {
    if (!sessionOpen) throw StateError('session closed');
    if (!readAllowed) throw StateError('access denied');
    final doc = _loadOnce();
    return doc.read(field);
  }

  RealDocument _loadOnce() {
    if (_initialized && _real != null) return _real!;
    if (_failed) throw StateError('terminal load failure');
    _attempts++;
    if (_attempts > 2) {
      _failed = true;
      throw StateError('retry exhausted');
    }
    if (alwaysFail || _attempts == 1) throw StateError('timeout');
    _real = RealDocument(key);
    _initialized = true;
    return _real!;
  }
}

void main() {
  final proxy = DocumentProxy('doc-42');
  // first access times out
  try {
    proxy.read('title');
  } catch (e) {
    print('[Proxy] First load failed: $e (coherent retryable state)');
  }
  // retry succeeds
  print('[Proxy] Retry load: ${proxy.read('title')}');
  // reuse initialization
  print('[Proxy] Reuse init: ${proxy.read('body')}');
  // partial failure: session closed
  final closed = DocumentProxy('doc-9', sessionOpen: false);
  try {
    closed.read('title');
  } catch (e) {
    print('[Proxy] Session closed: $e');
  }
  // auth failure
  final denied = DocumentProxy('doc-7', readAllowed: false);
  try {
    denied.read('title');
  } catch (e) {
    print('[Proxy] Access denied: $e');
  }
  // retry exhausted terminal
  final p2 = DocumentProxy('doc-x', alwaysFail: true);
  try { p2.read('a'); } catch (_) {}
  try { p2.read('a'); } catch (_) {}
  try {
    p2.read('a');
  } catch (e) {
    print('[Proxy] Terminal failure: $e');
  }
}
// EXPECTED:
// [Proxy] First load failed: Bad state: timeout (coherent retryable state)
// [Proxy] Retry load: doc-42:title
// [Proxy] Reuse init: doc-42:body
// [Proxy] Session closed: Bad state: session closed
// [Proxy] Access denied: Bad state: access denied
// [Proxy] Terminal failure: Bad state: retry exhausted
