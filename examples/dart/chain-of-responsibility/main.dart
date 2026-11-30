// Handler chain: Level1 -> Level2 -> Manager. Client sends to head only.
abstract class Handler {
  Handler? next;
  void handle(int severity);
}

class Level1 extends Handler {
  Level1(Handler? n) {
    next = n;
  }
  @override
  void handle(int severity) {
    if (severity <= 1) {
      print('[ChainOfResponsibility] Level1 handled ticket (severity $severity)');
    } else {
      print('[ChainOfResponsibility] Level1 passing ticket (severity $severity)');
      next?.handle(severity);
    }
  }
}

class Level2 extends Handler {
  @override
  void handle(int severity) {
    print('[ChainOfResponsibility] Level2 handled ticket (severity $severity)');
  }
}

void main() {
  Level1(Level2()).handle(2);
}
