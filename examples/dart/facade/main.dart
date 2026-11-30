// Subsystems = Lights, Screen, Sound. Facade = HomeTheater.startMovie.
// Client (Viewer) calls the one Facade step instead of three devices.
class Lights {
  // Subsystem: knows only how to dim itself.
  String dim() => '[Facade] Lights dimmed';
}

class Screen {
  // Subsystem: knows only how to lower itself.
  String lower() => '[Facade] Screen lowered';
}

class Sound {
  // Subsystem: knows only how to play picture with sound.
  String play() => '[Facade] Playing movie with picture and sound';
}

class HomeTheater {
  // Facade: owns the dim -> lower -> play order for the common path.
  final Lights lights;
  final Screen screen;
  final Sound sound;
  HomeTheater(this.lights, this.screen, this.sound);

  void startMovie() {
    print(lights.dim());
    print(screen.lower());
    print(sound.play());
  }
}

void main() {
  // Client: one call runs the whole movie-night routine.
  HomeTheater(Lights(), Screen(), Sound()).startMovie();
}
