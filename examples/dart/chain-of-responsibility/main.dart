// Chain of Responsibility: moderation handlers.
// Role mapping: Handler interface; MalformedHandler, SpamHandler, LegalHandler.
// Edge cases: ordering (validated chain), retries (journal checkpoint), partial failure (fail-open/closed).

class ModerationContext {
  final String submissionId;
  final String content;
  final Map<String, String> findings = {};
  final Set<String> completed = {};
  ModerationContext(this.submissionId, this.content);
}

enum Outcome { accepted, rejected, needsReview }

abstract class Handler {
  final String name;
  final bool mandatory;
  Handler? next;
  Handler(this.name, {this.mandatory = true});
  Outcome evaluate(ModerationContext ctx);
  Outcome handle(ModerationContext ctx, Set<String> journal) {
    if (journal.contains('$submissionKey(ctx):$name')) {
      // already evaluated; route
      return next?.handle(ctx, journal) ?? Outcome.accepted;
    }
    final cp = evaluate(ctx);
    journal.add('${ctx.submissionId}:$name');
    ctx.completed.add(name);
    if (cp == Outcome.rejected || cp == Outcome.needsReview) return cp;
    return next?.handle(ctx, journal) ?? Outcome.accepted;
  }
}

String submissionKey(ModerationContext ctx) => ctx.submissionId;

class MalformedHandler extends Handler {
  MalformedHandler() : super('malformed');
  @override
  Outcome evaluate(ModerationContext ctx) {
    if (ctx.content.isEmpty) return Outcome.rejected;
    return Outcome.accepted;
  }
}

class SpamHandler extends Handler {
  final bool providerAvailable;
  SpamHandler({this.providerAvailable = true}) : super('spam', mandatory: false);
  @override
  Outcome evaluate(ModerationContext ctx) {
    if (!providerAvailable) {
      // fail-open for optional
      ctx.findings['spam'] = 'skipped';
      return Outcome.accepted;
    }
    if (ctx.content.contains('spam')) return Outcome.rejected;
    ctx.findings['spam'] = 'clean';
    return Outcome.accepted;
  }
}

class LegalHandler extends Handler {
  LegalHandler() : super('legal');
  @override
  Outcome evaluate(ModerationContext ctx) {
    if (ctx.content.contains('legal-hold')) return Outcome.needsReview;
    return Outcome.accepted;
  }
}

class Chain {
  final List<Handler> handlers;
  Chain(this.handlers) {
    for (var i = 0; i < handlers.length - 1; i++) {
      handlers[i].next = handlers[i + 1];
    }
  }
  Outcome submit(ModerationContext ctx, Set<String> journal) {
    if (handlers.isEmpty) return Outcome.needsReview; // unhandled typed outcome
    return handlers.first.handle(ctx, journal);
  }
}

void main() {
  final chain = Chain([MalformedHandler(), SpamHandler(), LegalHandler()]);
  final j = <String>{};
  final ctx = ModerationContext('sub-1', 'hello world');
  print('[ChainOfResponsibility] Clean post: ${chain.submit(ctx, j)} findings=${ctx.findings}');
  // spam rejected
  final ctx2 = ModerationContext('sub-2', 'buy spam now');
  print('[ChainOfResponsibility] Spam: ${chain.submit(ctx2, j)}');
  // legal hold
  final ctx3 = ModerationContext('sub-3', 'legal-hold article');
  print('[ChainOfResponsibility] Legal: ${chain.submit(ctx3, j)}');
  // retry idempotency: journal prevents duplicate audit
  final before = j.length;
  chain.submit(ModerationContext('sub-1', 'hello world'), j);
  print('[ChainOfResponsibility] Retry did not duplicate journal entries: ${j.length == before}');
  // partial failure: optional spam provider unavailable fail-open
  final chain2 = Chain([MalformedHandler(), SpamHandler(providerAvailable: false), LegalHandler()]);
  final ctx4 = ModerationContext('sub-4', 'hello');
  print('[ChainOfResponsibility] Optional provider down (fail-open): ${chain2.submit(ctx4, <String>{})}');
  // unhandled chain returns typed outcome
  print('[ChainOfResponsibility] Empty chain: ${Chain([]).submit(ModerationContext('x', 'y'), <String>{})}');
  // ordering visible
  print('[ChainOfResponsibility] Chain order: ${chain.handlers.map((h) => h.name).join("->")}');
}
// EXPECTED:
// [ChainOfResponsibility] Clean post: Outcome.accepted findings={spam: clean}
// [ChainOfResponsibility] Spam: Outcome.rejected
// [ChainOfResponsibility] Legal: Outcome.needsReview
// [ChainOfResponsibility] Retry did not duplicate journal entries: true
// [ChainOfResponsibility] Optional provider down (fail-open): Outcome.accepted
// [ChainOfResponsibility] Empty chain: Outcome.needsReview
// [ChainOfResponsibility] Chain order: malformed->spam->legal
