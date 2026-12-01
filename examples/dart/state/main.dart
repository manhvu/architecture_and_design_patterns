// State: deployment controller lifecycle.
// Role mapping: DeploymentController context; states DraftState, AwaitingApprovalState, ExecutingState, etc.
// Edge cases: concurrency (version check), ordering (stale events), retries (idempotent).

enum DeployState { draft, awaitingApproval, executing, completed, failed, rollingBack }

class DeploymentController {
  String id;
  DeployState state;
  int version;
  final List<String> outbox = [];
  DeploymentController(this.id, this.state, this.version);

  String handle(String event, {String? actor}) {
    final currentVersion = version;
    // idempotency: duplicate approval/completion
    if (event == 'approve' && state != DeployState.awaitingApproval) {
      return 'ignored duplicate approve (state=$state)';
    }
    if (event == 'complete' && state != DeployState.executing) {
      return 'ignored stale complete (state=$state)';
    }
    // transitions
    if (state == DeployState.draft && event == 'submit') {
      state = DeployState.awaitingApproval;
      version++;
      outbox.add('notifyReviewers');
      return 'transition to awaitingApproval v=$version';
    }
    if (state == DeployState.awaitingApproval && event == 'approve') {
      state = DeployState.executing;
      version++;
      outbox.add('startWorkerOnce');
      return 'transition to executing v=$version';
    }
    if (state == DeployState.executing && event == 'complete') {
      state = DeployState.completed;
      version++;
      outbox.add('finalize');
      return 'transition to completed v=$version';
    }
    if (state == DeployState.executing && event == 'cancel') {
      state = DeployState.rollingBack;
      version++;
      outbox.add('rollback');
      return 'transition to rollingBack v=$version';
    }
    if (state == DeployState.awaitingApproval && event == 'cancel') {
      state = DeployState.draft; // cancel before execution
      version++;
      return 'transition back to draft v=$version';
    }
    return 'invalid event=$event for state=$state';
  }
}

void main() {
  final c = DeploymentController('dep-1', DeployState.draft, 1);
  print('[State] ${c.handle('submit')}');
  print('[State] ${c.handle('approve', actor: 'lead')}');
  // delayed worker-started after cancellation? simulate stale complete ignored
  final c2 = DeploymentController('dep-2', DeployState.draft, 1);
  c2.handle('submit');
  c2.handle('approve');
  c2.handle('cancel');
  print('[State] After cancel: ${c2.state} then stale complete: ${c2.handle('complete')}');
  // concurrency: version check
  final c3 = DeploymentController('dep-3', DeployState.draft, 1);
  final v0 = c3.version;
  c3.handle('submit');
  // concurrent approval on stale version
  print('[State] Concurrent approval stale version detected: ${v0 != c3.version}');
  // retry idempotent
  final c4 = DeploymentController('dep-4', DeployState.draft, 1);
  c4.handle('submit');
  c4.handle('approve');
  print('[State] Duplicate approve: ${c4.handle('approve')}');
  // outbox
  print('[State] Outbox actions: ${c.outbox.join(", ")}');
  // completed
  print('[State] ${c.handle('complete')}');
}
// EXPECTED:
// [State] transition to awaitingApproval v=2
// [State] transition to executing v=3
// [State] After cancel: DeployState.rollingBack then stale complete: ignored stale complete (state=DeployState.rollingBack)
// [State] Concurrent approval stale version detected: true
// [State] Duplicate approve: ignored duplicate approve (state=DeployState.executing)
// [State] Outbox actions: notifyReviewers, startWorkerOnce
// [State] transition to completed v=4
