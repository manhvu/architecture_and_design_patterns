// Mediator = ChatRoom routes everything. Colleagues = User handles.
struct ChatRoom;

impl ChatRoom {
    // Mediator: single routing point; users never reference each other.
    fn send(&self, from: &str, to: &str, text: &str) {
        println!("[Mediator] {from} -> {to} via room: {text}");
    }
}

struct User<'a> {
    name: &'a str,
    room: &'a ChatRoom,
}

impl<'a> User<'a> {
    fn send_to(&self, to: &User, text: &str) {
        self.room.send(self.name, to.name, text);
    }
}

fn main() {
    let room = ChatRoom;
    let alice = User { name: "Alice", room: &room };
    let bob = User { name: "Bob", room: &room };
    alice.send_to(&bob, "Hi Bob!");
    bob.send_to(&alice, "Hi Alice!");
}
