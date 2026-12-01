// Facade: AccountClosure coordinates subsystems.
// Role mapping: AccountClosureFacade; subsystems SessionService, SubscriptionService, LedgerService, AuditService.
// Edge cases: partial failure (completed steps), retries (same key), concurrency (version check).

class SessionService {
  List<String> revoked = [];
  void revoke(String accountId) => revoked.add(accountId);
}

class SubscriptionService {
  List<String> canceled = [];
  void cancel(String accountId) => canceled.add(accountId);
}

class LedgerService {
  bool blocked = false;
  String release(String accountId) => blocked ? 'blocked' : 'released';
}

class AuditService {
  List<String> records = [];
  void write(String accountId, String key) => records.add('$accountId:$key');
}

class ClosureProgress {
  final String accountId;
  final String requestKey;
  final List<String> completed = [];
  int version;
  ClosureProgress(this.accountId, this.requestKey, this.version);
}

class AccountClosureFacade {
  final SessionService sessions;
  final SubscriptionService subs;
  final LedgerService ledger;
  final AuditService audit;
  final Map<String, ClosureProgress> journal = {};
  int currentVersion = 1;

  AccountClosureFacade(this.sessions, this.subs, this.ledger, this.audit);

  String close(String accountId, String requestKey) {
    final progress = journal.putIfAbsent(requestKey, () => ClosureProgress(accountId, requestKey, currentVersion));
    if (progress.version != currentVersion) {
      return 'conflict: stale version';
    }
    // resume steps
    if (!progress.completed.contains('revokeSessions')) {
      sessions.revoke(accountId);
      progress.completed.add('revokeSessions');
    }
    if (!progress.completed.contains('cancelSubscriptions')) {
      subs.cancel(accountId);
      progress.completed.add('cancelSubscriptions');
    }
    String ledgerDecision = 'released';
    if (!progress.completed.contains('releaseHolds')) {
      ledgerDecision = ledger.release(accountId);
      if (ledgerDecision == 'released') progress.completed.add('releaseHolds');
    }
    if (ledgerDecision == 'blocked') {
      return 'blocked: completed=${progress.completed.join(",")}';
    }
    if (!progress.completed.contains('audit')) {
      audit.write(accountId, requestKey);
      progress.completed.add('audit');
    }
    return 'completed: ${progress.completed.join(",")}';
  }
}

void main() {
  final facade = AccountClosureFacade(SessionService(), SubscriptionService(), LedgerService(), AuditService());
  print('[Facade] First close: ${facade.close('acct-1', 'key-1')}');
  // retry same key resumes
  print('[Facade] Retry same key: ${facade.close('acct-1', 'key-1')}');
  // partial failure: ledger blocked
  final f2 = AccountClosureFacade(SessionService(), SubscriptionService(), (LedgerService()..blocked = true), AuditService());
  print('[Facade] Partial/compensation: ${f2.close('acct-2', 'key-2')}');
  // concurrency: version conflict
  facade.currentVersion = 2;
  print('[Facade] Concurrent stale version: ${facade.close('acct-1', 'key-1')}');
}
// EXPECTED:
// [Facade] First close: completed: revokeSessions,cancelSubscriptions,releaseHolds,audit
// [Facade] Retry same key: completed: revokeSessions,cancelSubscriptions,releaseHolds,audit
// [Facade] Partial/compensation: blocked: completed=revokeSessions,cancelSubscriptions
// [Facade] Concurrent stale version: conflict: stale version
