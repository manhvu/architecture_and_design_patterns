// Context = Player (holds current State). States = Stopped/Playing/Paused.
abstract class PlayerState {
  String get name;
  PlayerState pressPlay();
  PlayerState pressPause();
}

class Stopped implements PlayerState {
  @override
  String get name => 'Stopped';
  @override
  PlayerState pressPlay() => Playing();
  @override
  PlayerState pressPause() => this;
}

class Playing implements PlayerState {
  @override
  String get name => 'Playing';
  @override
  PlayerState pressPlay() => this;
  @override
  PlayerState pressPause() => Paused();
}

class Paused implements PlayerState {
  @override
  String get name => 'Paused';
  @override
  PlayerState pressPlay() => Playing();
  @override
  PlayerState pressPause() => this;
}

class Player {
  // Context: delegates each press to the current state object.
  PlayerState state = Stopped();
  void pressPlay() {
    final next = state.pressPlay();
    print('[State] ${state.name} -> ${next.name}');
    state = next;
  }

  void pressPause() {
    final next = state.pressPause();
    print('[State] ${state.name} -> ${next.name}');
    state = next;
  }
}

void main() {
  final player = Player();
  player.pressPlay();
  player.pressPause();
  player.pressPlay();
}
