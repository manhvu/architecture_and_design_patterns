// Context = Player (holds current State). States = Stopped/Playing/Paused.
trait PlayerState {
    fn name(&self) -> &'static str;
    fn press_play(self: Box<Self>) -> Box<dyn PlayerState>;
    fn press_pause(self: Box<Self>) -> Box<dyn PlayerState>;
}

struct Stopped;
impl PlayerState for Stopped {
    fn name(&self) -> &'static str {
        "Stopped"
    }
    fn press_play(self: Box<Self>) -> Box<dyn PlayerState> {
        Box::new(Playing)
    }
    fn press_pause(self: Box<Self>) -> Box<dyn PlayerState> {
        self
    }
}

struct Playing;
impl PlayerState for Playing {
    fn name(&self) -> &'static str {
        "Playing"
    }
    fn press_play(self: Box<Self>) -> Box<dyn PlayerState> {
        self
    }
    fn press_pause(self: Box<Self>) -> Box<dyn PlayerState> {
        Box::new(Paused)
    }
}

struct Paused;
impl PlayerState for Paused {
    fn name(&self) -> &'static str {
        "Paused"
    }
    fn press_play(self: Box<Self>) -> Box<dyn PlayerState> {
        Box::new(Playing)
    }
    fn press_pause(self: Box<Self>) -> Box<dyn PlayerState> {
        self
    }
}

struct Player {
    // Context: delegates each press to the current state object.
    state: Box<dyn PlayerState>,
}

impl Player {
    fn press_play(&mut self) {
        let old = std::mem::replace(&mut self.state, Box::new(Stopped));
        let old_name = old.name();
        self.state = old.press_play();
        println!("[State] {old_name} -> {}", self.state.name());
    }
    fn press_pause(&mut self) {
        let old = std::mem::replace(&mut self.state, Box::new(Stopped));
        let old_name = old.name();
        self.state = old.press_pause();
        println!("[State] {old_name} -> {}", self.state.name());
    }
}

fn main() {
    let mut player = Player { state: Box::new(Stopped) };
    player.press_play();
    player.press_pause();
    player.press_play();
}
