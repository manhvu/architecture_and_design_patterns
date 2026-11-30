// Singleton: single AuditLog instance shared by all callers.
// Get Instance = factory constructor; The One Instance = _instance.
class AuditLog {
  static final AuditLog _instance = AuditLog._internal();
  int writes = 0;

  factory AuditLog() => _instance;
  AuditLog._internal();

  void write(String msg) => writes++;
}

void main() {
  final a = AuditLog();
  final b = AuditLog();
  a.write('boot');
  b.write('ready');
  print('[Singleton] same instance: ${identical(a, b)} (${a.hashCode})');
  print('[Singleton] write count: ${a.writes}');
}
