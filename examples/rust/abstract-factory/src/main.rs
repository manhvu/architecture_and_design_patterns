// Abstract factory builds matching family.
trait Button { fn render(&self) -> String; }
trait Checkbox { fn render(&self) -> String; }
struct LightButton;
impl Button for LightButton {
    fn render(&self) -> String { "[Abstract-Factory] Light: button rendered".into() }
}
struct LightCheckbox;
impl Checkbox for LightCheckbox {
    fn render(&self) -> String { "[Abstract-Factory] Light: checkbox rendered".into() }
}
struct DarkButton;
impl Button for DarkButton {
    fn render(&self) -> String { "[Abstract-Factory] Dark: button rendered".into() }
}
struct DarkCheckbox;
impl Checkbox for DarkCheckbox {
    fn render(&self) -> String { "[Abstract-Factory] Dark: checkbox rendered".into() }
}
fn render<B: Button, C: Checkbox>(b: B, c: C) {
    println!("{}", b.render());
    println!("{}", c.render());
}
fn main() {
    render(LightButton, LightCheckbox);
    render(DarkButton, DarkCheckbox);
}
