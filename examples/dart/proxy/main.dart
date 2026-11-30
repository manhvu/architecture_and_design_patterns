// Subject = Photo (display step). RealSubject = RealImage (costly load).
// Proxy controls RealImage: loads once on first display, caches afterwards.
class RealImage {
  // RealSubject: the expensive file load plus display.
  final String name;
  RealImage._(this.name);

  static RealImage load(String name) {
    print('[Proxy] Loading $name from disk...');
    return RealImage._(name);
  }

  void display() => print('[Proxy] Displaying $name');
}

abstract class Photo {
  // Subject: the contract the gallery depends on.
  void display();
}

class ImageProxy implements Photo {
  // Proxy: same display step, with a cached copy of the RealSubject.
  final String name;
  RealImage? _real;
  ImageProxy(this.name);

  @override
  void display() {
    final cached = _real;
    if (cached == null) {
      _real = RealImage.load(name);
      _real!.display();
    } else {
      print('[Proxy] Displaying $name (from cache)');
    }
  }
}

void main() {
  // Client (Gallery) displays through the Proxy contract twice.
  final photo = ImageProxy('photo.png');
  photo.display();
  photo.display();
}
