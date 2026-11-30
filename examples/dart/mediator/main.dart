// Mediator = ChatRoom routes everything. Colleagues = User objects.
class ChatRoom {
  // Mediator: single routing point; users never reference each other.
  void send(User from, User to, String text) {
    print('[Mediator] ${from.name} -> ${to.name} via room: $text');
  }
}

class User {
  final String name;
  final ChatRoom room;
  User(this.name, this.room);
  void sendTo(User to, String text) => room.send(this, to, text);
}

void main() {
  final room = ChatRoom();
  final alice = User('Alice', room);
  final bob = User('Bob', room);
  alice.sendTo(bob, 'Hi Bob!');
  bob.sendTo(alice, 'Hi Alice!');
}
