// Adapter: InventoryPort over legacy SOAP client.
// Role mapping: InventoryAdapter implements InventoryPort; LegacySoapClient.
// Edge cases: retries (correlation key), partial failure (accepted/rejected lines), ordering (match by line id).

class ReservationCommand {
  final String reservationKey;
  final List<String> skus;
  ReservationCommand(this.reservationKey, this.skus);
}

class ReservationResult {
  final List<String> accepted;
  final List<String> rejected;
  final String reservationKey;
  ReservationResult(this.accepted, this.rejected, this.reservationKey);
  String describe() => 'accepted=${accepted.join(",")} rejected=${rejected.join(",")} key=$reservationKey';
}

class LegacyReply {
  final String outcome; // OK, UNKNOWN
  final List<Map<String, String>> lines; // sku,status
  LegacyReply(this.outcome, this.lines);
}

class LegacySoapClient {
  int calls = 0;
  LegacyReply reserveOrQuery(String correlation, List<String> skus) {
    calls++;
    // simulate ambiguous outcome on first call
    if (calls == 1) {
      return LegacyReply('UNKNOWN', []);
    }
    // second call returns out-of-order statuses
    return LegacyReply('OK', [
      {'sku': skus.length > 1 ? skus[1] : skus[0], 'status': 'rejected'},
      {'sku': skus[0], 'status': 'accepted'},
    ]);
  }
}

class InventoryAdapter {
  final LegacySoapClient client;
  InventoryAdapter(this.client);

  ReservationResult reserve(ReservationCommand cmd) {
    final reply = client.reserveOrQuery(cmd.reservationKey, cmd.skus);
    if (reply.outcome == 'UNKNOWN') {
      // retry with same correlation key
      final retry = client.reserveOrQuery(cmd.reservationKey, cmd.skus);
      if (retry.outcome == 'UNKNOWN') {
        return ReservationResult([], [], cmd.reservationKey); // pending
      }
      return _map(retry, cmd);
    }
    return _map(reply, cmd);
  }

  ReservationResult _map(LegacyReply reply, ReservationCommand cmd) {
    final accepted = <String>[];
    final rejected = <String>[];
    // match by sku (stable id), not list position
    final bySku = {for (var l in reply.lines) l['sku']!: l};
    for (final sku in cmd.skus) {
      final line = bySku[sku];
      if (line == null) continue;
      if (line['status'] == 'accepted') accepted.add(sku);
      else rejected.add(sku);
    }
    return ReservationResult(accepted, rejected, cmd.reservationKey);
  }
}

void main() {
  final client = LegacySoapClient();
  final adapter = InventoryAdapter(client);
  final cmd = ReservationCommand('res-1', ['sku-a', 'sku-b']);
  final r1 = adapter.reserve(cmd);
  print('[Adapter] First reserve (ambiguous->retry): ${r1.describe()}');
  // partial failure: accepted+rejected
  print('[Adapter] Partial result preserved: accepted=${r1.accepted.length} rejected=${r1.rejected.length}');
  // ordering: matched by sku not position
  print('[Adapter] Out-of-order matched by id: ${r1.accepted.contains('sku-a') && r1.rejected.contains('sku-b')}');
  // retry idempotency: same correlation key used
  print('[Adapter] Legacy calls made: ${client.calls} (same correlation key reused)');
}
// EXPECTED:
// [Adapter] First reserve (ambiguous->retry): accepted=sku-a rejected=sku-b key=res-1
// [Adapter] Partial result preserved: accepted=1 rejected=1
// [Adapter] Out-of-order matched by id: true
// [Adapter] Legacy calls made: 2 (same correlation key reused)
