// Prototype: derive Clone, clone base then tweak.
#[derive(Clone)]
struct Goblin {
    hp: u32,
    speed: u32,
}
fn main() {
    let base = Goblin { hp: 100, speed: 10 };
    let mut fast = base.clone();
    fast.speed = 16;
    let mut strong = base.clone();
    strong.hp = 140;
    println!("[Prototype] Base goblin hp={} speed={}", base.hp, base.speed);
    println!("[Prototype] Fast clone hp={} speed={}", fast.hp, fast.speed);
    println!("[Prototype] Strong clone hp={} speed={}", strong.hp, strong.speed);
}
