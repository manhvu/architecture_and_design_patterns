// Context (Order) delegates to Strategy trait PayMethod.
// Concrete strategies: CardPay, CashPay.
trait PayMethod {
    fn pay(&self, amount: u32) -> String;
}

struct CardPay;
impl PayMethod for CardPay {
    fn pay(&self, amount: u32) -> String {
        format!("[Strategy] Paying ${amount} by card (gateway approved)")
    }
}

struct CashPay;
impl PayMethod for CashPay {
    fn pay(&self, amount: u32) -> String {
        format!("[Strategy] Paying ${amount} by cash (drawer opened)")
    }
}

struct Order<T: PayMethod> {
    method: T,
}

impl<T: PayMethod> Order<T> {
    fn checkout(&self, amount: u32) {
        println!("{}", self.method.pay(amount));
    }
}

fn main() {
    Order { method: CardPay }.checkout(100);
    Order { method: CashPay }.checkout(100);
}
