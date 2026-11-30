// Invoker = Remote. Command = on/off actions with undo. Receiver = Light.
class Light {
  bool isOn = false;
  void on() => isOn = true;
  void off() => isOn = false;
}

class Command {
  final void Function() run;
  final void Function() undo;
  Command(this.run, this.undo);
}

class Remote {
  final List<Command> _history = [];
  void press(Command cmd) {
    cmd.run();
    _history.add(cmd);
  }

  void undoLast() {
    if (_history.isNotEmpty) _history.removeLast().undo();
  }
}

void main() {
  final light = Light();
  final remote = Remote();
  remote.press(Command(light.on, light.off));
  print('[Command] Light is ${light.isOn ? 'ON' : 'OFF'}');
  remote.undoLast();
  print('[Command] Undo: light is ${light.isOn ? 'ON' : 'OFF'}');
}
