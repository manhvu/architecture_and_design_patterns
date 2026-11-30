// Elements = Circle, Square (each has accept). Visitors = Area, Export.
// Client = main pairing shapes with visitors.
trait Shape {
    fn accept(&self, v: &mut dyn ShapeVisitor);
}

trait ShapeVisitor {
    fn visit_circle(&mut self, c: &Circle);
    fn visit_square(&mut self, s: &Square);
}

struct Circle {
    radius: f64,
}
impl Shape for Circle {
    fn accept(&self, v: &mut dyn ShapeVisitor) {
        v.visit_circle(self);
    }
}

struct Square {
    side: f64,
}
impl Shape for Square {
    fn accept(&self, v: &mut dyn ShapeVisitor) {
        v.visit_square(self);
    }
}

struct Area;
impl ShapeVisitor for Area {
    fn visit_circle(&mut self, c: &Circle) {
        println!("[Visitor] Circle area = {:.2}", 3.14 * c.radius * c.radius);
    }
    fn visit_square(&mut self, s: &Square) {
        println!("[Visitor] Square area = {}", s.side * s.side);
    }
}

struct Export {
    count: usize,
}
impl ShapeVisitor for Export {
    fn visit_circle(&mut self, _c: &Circle) {
        self.count += 1;
    }
    fn visit_square(&mut self, _s: &Square) {
        self.count += 1;
    }
}

fn main() {
    let shapes: Vec<Box<dyn Shape>> =
        vec![Box::new(Circle { radius: 2.0 }), Box::new(Square { side: 4.0 })];
    let mut area = Area;
    for s in &shapes {
        s.accept(&mut area);
    }
    let mut export = Export { count: 0 };
    for s in &shapes {
        s.accept(&mut export);
    }
    println!("[Visitor] Exported {} shapes", export.count);
}
