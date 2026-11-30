// Subsystems = Lights, Screen, Sound. Facade = HomeTheater::start_movie.
// Client (Viewer) calls the one Facade step instead of three devices.
struct Lights;

// Subsystem: knows only how to dim itself.
impl Lights {
    fn dim(&self) -> &'static str {
        "[Facade] Lights dimmed"
    }
}

struct Screen;

// Subsystem: knows only how to lower itself.
impl Screen {
    fn lower(&self) -> &'static str {
        "[Facade] Screen lowered"
    }
}

struct Sound;

// Subsystem: knows only how to play picture with sound.
impl Sound {
    fn play(&self) -> &'static str {
        "[Facade] Playing movie with picture and sound"
    }
}

struct HomeTheater {
    // Facade: owns the dim -> lower -> play order for the common path.
    lights: Lights,
    screen: Screen,
    sound: Sound,
}

impl HomeTheater {
    fn start_movie(&self) {
        println!("{}", self.lights.dim());
        println!("{}", self.screen.lower());
        println!("{}", self.sound.play());
    }
}

fn main() {
    // Client: one call runs the whole movie-night routine.
    let theater = HomeTheater {
        lights: Lights,
        screen: Screen,
        sound: Sound,
    };
    theater.start_movie();
}
