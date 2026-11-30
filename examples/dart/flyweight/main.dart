// Flyweight = font style record shared across glyphs.
// Factory = StyleFactory caches one record per style name.
// Context = lightweight Glyph (position + style reference).
class FontStyle {
  // Flyweight: the shared, heavy, reusable state.
  final String name;
  final String fontData;
  FontStyle(this.name, this.fontData);
}

class StyleFactory {
  // Factory: hands out the same record for repeat style requests.
  final Map<String, FontStyle> _cache = {};
  FontStyle style(String name) =>
      _cache.putIfAbsent(name, () => FontStyle(name, '${name}-font-data'));
  int get sharedCount => _cache.length;
}

class Glyph {
  // Context: tiny per-item data plus a shared Flyweight reference.
  final int pos;
  final FontStyle style;
  Glyph(this.pos, this.style);
}

void main() {
  // Client renders 1000 glyphs through the factory: only 2 shared records.
  final factory = StyleFactory();
  final glyphs = <Glyph>[];
  for (var i = 1; i <= 1000; i++) {
    final name = i.isEven ? 'bold' : 'italic';
    glyphs.add(Glyph(i, factory.style(name)));
  }
  final total = glyphs.length;
  final shared = factory.sharedCount;
  print('[Flyweight] Total glyphs: $total, shared styles: $shared');
  print('[Flyweight] Reused font data ${total - shared} times');
}
