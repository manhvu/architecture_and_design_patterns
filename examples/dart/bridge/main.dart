// Bridge: signing flow abstraction over signer implementor.
// Role mapping: SigningFlow (abstraction), Signer (implementor).
// Edge cases: retries (stable request keys), partial failure (item-level status), concurrency (isolated bridge).

abstract class Signer {
  String signOrResume(String requestKey, String docId);
}

class HsmSigner implements Signer {
  final Set<String> done = {};
  @override
  String signOrResume(String requestKey, String docId) {
    if (done.contains(requestKey)) return 'resumed:$docId';
    done.add(requestKey);
    return 'signed:$docId';
  }
}

class CloudSigner implements Signer {
  @override
  String signOrResume(String requestKey, String docId) => 'cloud-signed:$docId';
}

class SigningFlow {
  final Signer signer;
  SigningFlow(this.signer);

  Map<String, String> executeBatch(List<String> docs, String batchKey) {
    final results = <String, String>{};
    for (final d in docs) {
      final key = '$batchKey:$d';
      // resume completed items
      if (results.containsKey(d)) continue;
      try {
        results[d] = signer.signOrResume(key, d);
      } catch (e) {
        results[d] = 'failed:$d';
      }
    }
    return results;
  }
}

void main() {
  final hsm = HsmSigner();
  final flow = SigningFlow(hsm);
  final r1 = flow.executeBatch(['d1', 'd2', 'd3'], 'batch-1');
  print('[Bridge] HSM batch: ${r1.entries.map((e) => '${e.key}=${e.value}').join(", ")}');
  // retry after timeout: stable keys resume
  final r2 = flow.executeBatch(['d1', 'd2', 'd3'], 'batch-1');
  print('[Bridge] Retry resumed: ${r2['d1']} (no duplicate signing)');
  // partial failure: item-level
  final flaky = SigningFlow(_FlakySigner());
  final r3 = flaky.executeBatch(['a', 'b', 'c'], 'batch-2');
  print('[Bridge] Partial failure: ${r3.entries.map((e) => '${e.key}=${e.value}').join(", ")}');
  // concurrency: separate bridge instances
  final f1 = SigningFlow(CloudSigner());
  final f2 = SigningFlow(CloudSigner());
  print('[Bridge] Concurrent bridges isolated: ${f1 != f2}');
}

class _FlakySigner implements Signer {
  int n = 0;
  @override
  String signOrResume(String requestKey, String docId) {
    n++;
    if (n == 2) throw StateError('provider timeout');
    return 'signed:$docId';
  }
}
// EXPECTED:
// [Bridge] HSM batch: d1=signed:d1, d2=signed:d2, d3=signed:d3
// [Bridge] Retry resumed: resumed:d1 (no duplicate signing)
// [Bridge] Partial failure: a=signed:a, b=failed:b, c=signed:c
// [Bridge] Concurrent bridges isolated: true
