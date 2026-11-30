// Creator owns alert flow; concrete creators pick product.
trait Sender { fn send(&self, msg: &str) -> String; }
struct EmailSender;
impl Sender for EmailSender {
    fn send(&self, m: &str) -> String { format!("[Factory-Method] Email sent via SMTP: {m}") }
}
struct SmsSender;
impl Sender for SmsSender {
    fn send(&self, m: &str) -> String { format!("[Factory-Method] SMS sent via carrier: {m}") }
}
fn alert<S: Sender>(s: S, m: &str) { println!("{}", s.send(m)); }
fn main() {
    alert(EmailSender, "hello");
    alert(SmsSender, "hello");
}
