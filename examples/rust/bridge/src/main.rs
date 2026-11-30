// Implementor = Device trait. ConcreteImplementors = SonyTV, LGSpeaker.
// Abstraction = BasicRemote. RefinedAbstraction = MuteRemote.
// Implementor: the shared brand contract.
trait Device {
    fn turn_on(&self) -> String;
    fn mute(&self) -> String;
}

struct SonyTV;

// ConcreteImplementor: one device brand.
impl Device for SonyTV {
    fn turn_on(&self) -> String {
        "Sony TV is on".to_string()
    }
    fn mute(&self) -> String {
        "Sony TV muted".to_string()
    }
}

struct LGSpeaker;

// ConcreteImplementor: a second device brand.
impl Device for LGSpeaker {
    fn turn_on(&self) -> String {
        "LG speaker is on".to_string()
    }
    fn mute(&self) -> String {
        "LG speaker muted".to_string()
    }
}

// Abstraction: delegates the power step to the Device implementor.
struct BasicRemote<D: Device> {
    device: D,
}

// RefinedAbstraction: extends the remote, still delegating to Device.
struct MuteRemote<D: Device> {
    device: D,
}

fn main() {
    // Client pairs any remote with any brand through the bridge.
    let basic = BasicRemote { device: SonyTV };
    println!("[Bridge] {} (basic remote)", basic.device.turn_on());
    let quiet = MuteRemote { device: LGSpeaker };
    println!("[Bridge] {} (mute remote)", quiet.device.mute());
}
