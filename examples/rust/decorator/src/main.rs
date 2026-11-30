// Component = Coffee trait. ConcreteComponent = BlackCoffee.
// Decorators = Milk, Sugar wrap an inner coffee and extend it.
// Component: the shared drink contract.
trait Coffee {
    fn describe(&self) -> String;
    fn cost(&self) -> u32;
}

// ConcreteComponent: the plain base drink.
struct BlackCoffee;

impl Coffee for BlackCoffee {
    fn describe(&self) -> String {
        "Black coffee".to_string()
    }
    fn cost(&self) -> u32 {
        2
    }
}

// Decorator: Milk wraps any coffee, extending description and cost.
struct Milk<C: Coffee> {
    inner: C,
}

// Decorator: Sugar wraps any coffee, extending description and cost.
struct Sugar<C: Coffee> {
    inner: C,
}

impl<C: Coffee> Coffee for Milk<C> {
    fn describe(&self) -> String {
        format!("{}, milk", self.inner.describe())
    }
    fn cost(&self) -> u32 {
        self.inner.cost() + 1
    }
}

impl<C: Coffee> Coffee for Sugar<C> {
    fn describe(&self) -> String {
        format!("{}, sugar", self.inner.describe())
    }
    fn cost(&self) -> u32 {
        self.inner.cost()
    }
}

fn show(c: &impl Coffee) -> String {
    format!("[Decorator] {}: ${}", c.describe(), c.cost())
}

fn main() {
    // Client stacks decorators around the base at runtime.
    let plain = BlackCoffee;
    let loaded = Sugar { inner: Milk { inner: BlackCoffee } };
    println!("{}", show(&plain));
    println!("{}", show(&loaded));
}
