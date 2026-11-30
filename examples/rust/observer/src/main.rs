// Subject = Order (holds subscribers, broadcasts). Observers = Email, Sms.
trait Observer {
    fn update(&self, status: &str);
}

struct Email;
impl Observer for Email {
    fn update(&self, status: &str) {
        println!("[Observer] Email notified: {status}");
    }
}

struct Sms;
impl Observer for Sms {
    fn update(&self, status: &str) {
        println!("[Observer] SMS notified: {status}");
    }
}

struct Order {
    observers: Vec<Box<dyn Observer>>,
}

impl Order {
    // Subject: one status change reaches every subscriber.
    fn set_status(&self, status: &str) {
        let full = format!("Order #42 {status}");
        println!("[Observer] {full}");
        for o in &self.observers {
            o.update(&full);
        }
    }
}

fn main() {
    let order = Order {
        observers: vec![Box::new(Email), Box::new(Sms)],
    };
    order.set_status("shipped");
}
