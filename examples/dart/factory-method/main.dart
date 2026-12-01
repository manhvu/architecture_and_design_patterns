// Creator owns import workflow; Concrete creators pick connector.
// Products ConnectorA/ConnectorB share writeBatch/close.
// Edge cases: concurrency (per-job pool), retries (reuse import key), partial failure (close on creation error).
abstract class Connector {
  String writeBatch(List<String> records, String importKey);
  void close();
}

class ConnectorA implements Connector {
  ConnectorA(this.credentials, this.poolId);
  final String credentials;
  final int poolId;
  bool closed = false;
  @override
  String writeBatch(List<String> records, String importKey) =>
      'A:${records.length} accepted key=$importKey pool=$poolId';
  @override
  void close() => closed = true;
}

class ConnectorB implements Connector {
  ConnectorB(this.endpoint, this.credentials);
  final String endpoint;
  final String credentials;
  bool closed = false;
  @override
  String writeBatch(List<String> records, String importKey) =>
      'B:${records.length} accepted key=$importKey';
  @override
  void close() => closed = true;
}

abstract class ImportJob {
  final String importKey;
  final String tenant;
  ImportJob(this.tenant, this.importKey);
  Connector createConnector();
  String run(List<String> records) {
    Connector connector;
    try {
      connector = createConnector();
    } catch (e) {
      return 'creation failed: $e (retryable=true)';
    }
    try {
      final validated = records.where((r) => r.isNotEmpty).toList();
      final result = connector.writeBatch(validated, importKey);
      return result;
    } finally {
      connector.close();
    }
  }
}

class TenantAJob extends ImportJob {
  TenantAJob(String tenant, String key) : super(tenant, key);
  int _poolCounter = 0;
  @override
  Connector createConnector() {
    _poolCounter++;
    return ConnectorA('secret-$tenant', _poolCounter);
  }
}

class TenantBJob extends ImportJob {
  TenantBJob(String tenant, String key) : super(tenant, key);
  @override
  Connector createConnector() {
    if (tenant == 'bad') throw StateError('credentials open failed');
    return ConnectorB('https://b', 'secret-$tenant');
  }
}

void main() {
  final jobA = TenantAJob('acme', 'job-7');
  print('[Factory-Method] TenantA import: ${jobA.run(['r1', 'r2', ''])}');
  final jobB = TenantBJob('globex', 'job-9');
  print('[Factory-Method] TenantB import: ${jobB.run(['x1', ''])}');
  // retry reuses import key with a fresh connector; source offset unchanged
  print('[Factory-Method] Retry reused key job-7: ${jobA.run(['r1', 'r2', ''])} (offset unchanged)');
  // partial failure closes temp resources
  final bad = TenantBJob('bad', 'job-x');
  print('[Factory-Method] Partial failure: ${bad.run(['r1'])}');
}
// EXPECTED:
// [Factory-Method] TenantA import: A:2 accepted key=job-7 pool=1
// [Factory-Method] TenantB import: B:1 accepted key=job-9
// [Factory-Method] Retry reused key job-7: A:2 accepted key=job-7 pool=2 (offset unchanged)
// [Factory-Method] Partial failure: creation failed: Bad state: credentials open failed (retryable=true)
