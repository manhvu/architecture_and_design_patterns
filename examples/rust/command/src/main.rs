// Invoker = Remote. Command = run/undo fn pairs. Receiver = Light.
struct Light {
    is_on: bool,
}

fn light_on(l: &mut Light) {
    l.is_on = true;
}
fn light_off(l: &mut Light) {
    l.is_on = false;
}

// Command packages one request plus its undo step.
struct Command {
    run: fn(&mut Light),
    undo: fn(&mut Light),
}

struct Remote {
    history: Vec<Command>,
}

impl Remote {
    // Invoker: runs commands against the receiver, remembers them.
    fn press(&mut self, target: &mut Light, cmd: Command) {
        (cmd.run)(target);
        self.history.push(cmd);
    }
    fn undo_last(&mut self, target: &mut Light) {
        if let Some(cmd) = self.history.pop() {
            (cmd.undo)(target);
        }
    }
}

fn state(on: bool) -> &'static str {
    if on { "ON" } else { "OFF" }
}

fn main() {
    let mut light = Light { is_on: false };
    let mut remote = Remote { history: Vec::new() };
    remote.press(&mut light, Command { run: light_on, undo: light_off });
    println!("[Command] Light is {}", state(light.is_on));
    remote.undo_last(&mut light);
    println!("[Command] Undo: light is {}", state(light.is_on));
}
