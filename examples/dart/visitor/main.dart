// Elements = Circle, Square (each has accept). Visitors = Area, Export.
// Client = main pairing shapes with visitors.
abstract class Shape {
  void accept(ShapeVisitor visitor);
}

abstract class ShapeVisitor {
  void visitCircle(Circle c);
  void visitSquare(Square s);
}

class Circle implements Shape {
  final double radius;
  Circle(this.radius);
  @override
  void accept(ShapeVisitor visitor) => visitor.visitCircle(this);
}

class Square implements Shape {
  final double side;
  Square(this.side);
  @override
  void accept(ShapeVisitor visitor) => visitor.visitSquare(this);
}

class AreaVisitor implements ShapeVisitor {
  @override
  void visitCircle(Circle c) =>
      print('[Visitor] Circle area = ${(3.14 * c.radius * c.radius).toStringAsFixed(2)}');
  @override
  void visitSquare(Square s) => print('[Visitor] Square area = ${(s.side * s.side).toStringAsFixed(0)}');
}

class ExportVisitor implements ShapeVisitor {
  int count = 0;
  @override
  void visitCircle(Circle c) => count++;
  @override
  void visitSquare(Square s) => count++;
}

void main() {
  final shapes = [Circle(2), Square(4)];
  final area = AreaVisitor();
  for (final s in shapes) {
    s.accept(area);
  }
  final export = ExportVisitor();
  for (final s in shapes) {
    s.accept(export);
  }
  print('[Visitor] Exported ${export.count} shapes');
}
