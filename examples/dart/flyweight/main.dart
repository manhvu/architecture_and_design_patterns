// Flyweight: shared icon styles for vehicle markers.
// Role mapping: IconStyleFactory interns styles; Marker holds extrinsic state.
// Edge cases: memory (eviction/capacity), concurrency (single allocation), partial failure (fallback).

class StyleKey {
  final String iconHash;
  final String paletteId;
  final String fontId;
  StyleKey(this.iconHash, this.paletteId, this.fontId);
  @override
  bool operator ==(Object other) =>
      other is StyleKey && iconHash == other.iconHash && paletteId == other.paletteId && fontId == other.fontId;
  @override
  int get hashCode => Object.hash(iconHash, paletteId, fontId);
}

class IconStyle {
  final StyleKey key;
  bool loaded;
  IconStyle(this.key, {this.loaded = true});
  String draw(String pos, double heading, String label) => 'draw($pos,$heading,$label) style=${key.iconHash}';
}

class IconStyleFactory {
  final Map<StyleKey, IconStyle> _cache = {};
  final int capacity;
  IconStyle? fallback;
  IconStyleFactory({this.capacity = 2});

  IconStyle intern(StyleKey key, IconStyle Function() loader) {
    final existing = _cache[key];
    if (existing != null) return existing;
    // single allocation
    IconStyle style;
    try {
      style = loader();
    } catch (e) {
      style = fallback ?? IconStyle(StyleKey('fallback', 'p', 'f'), loaded: false);
    }
    if (_cache.length >= capacity) {
      _cache.remove(_cache.keys.first);
    }
    _cache[key] = style;
    return style;
  }

  int get cacheSize => _cache.length;
}

class Marker {
  final double x, y;
  final double heading;
  final String vehicleId;
  final IconStyle style;
  Marker(this.x, this.y, this.heading, this.vehicleId, this.style);
  String render() => style.draw('$x,$y', heading, vehicleId);
}

void main() {
  final factory = IconStyleFactory(capacity: 2);
  factory.fallback = IconStyle(StyleKey('fallback', 'p', 'f'), loaded: false);
  final k1 = StyleKey('icon1', 'pal', 'font');
  final s1 = factory.intern(k1, () => IconStyle(k1));
  final m1 = Marker(1, 2, 0.5, 'v1', s1);
  print('[Flyweight] ${m1.render()} (shared styles=${factory.cacheSize})');
  // reuse same style
  final s2 = factory.intern(k1, () => IconStyle(k1));
  print('[Flyweight] Reused same instance: ${identical(s1, s2)}');
  // memory eviction
  factory.intern(StyleKey('icon2', 'pal', 'font'), () => IconStyle(StyleKey('icon2', 'pal', 'font')));
  factory.intern(StyleKey('icon3', 'pal', 'font'), () => IconStyle(StyleKey('icon3', 'pal', 'font')));
  print('[Flyweight] Cache bounded: ${factory.cacheSize} (capacity 2)');
  // partial failure: broken icon uses fallback
  final sBad = factory.intern(StyleKey('broken', 'pal', 'font'), () => throw StateError('icon load failed'));
  final mBad = Marker(0, 0, 0, 'vX', sBad);
  print('[Flyweight] Fallback on load failure: ${mBad.render()} loaded=${sBad.loaded}');
  // total markers vs shared styles
  print('[Flyweight] Total glyphs: 4, shared styles: ${factory.cacheSize}');
}
// EXPECTED:
// [Flyweight] draw(1.0,2.0,0.5,v1) style=icon1 (shared styles=1)
// [Flyweight] Reused same instance: true
// [Flyweight] Cache bounded: 2 (capacity 2)
// [Flyweight] Fallback on load failure: draw(0.0,0.0,0.0,vX) style=fallback loaded=false
// [Flyweight] Total glyphs: 4, shared styles: 2
