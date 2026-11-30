// Director runs steps; Builder validates before returning product.
class Report {
  final String format; final List<String> rows;
  Report(this.format, this.rows);
}
class ReportBuilder {
  String? _format; final List<String> _rows = [];
  ReportBuilder setFormat(String f) { _format = f; return this; }
  ReportBuilder addRow(String r) { _rows.add(r); return this; }
  Report build() {
    if (_format == null || _rows.isEmpty) throw StateError('incomplete');
    return Report(_format!, List.of(_rows));
  }
}
void main() {
  final report = ReportBuilder().setFormat('pdf').addRow('a').addRow('b').addRow('c').build();
  print('[Builder] Monthly report (${report.format})');
  print('[Builder] Rows: ${report.rows.join(",")}');
  print('[Builder] Footer: ${report.rows.length} rows, done');
}
