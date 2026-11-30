// Abstraction = Remote. RefinedAbstraction = MuteRemote.
// Implementor = Device. ConcreteImplementors = SonyTV, LGSpeaker.
abstract class Device {
  // Implementor: the shared brand contract.
  String turnOn();
  String mute();
}

class SonyTV implements Device {
  // ConcreteImplementor: one device brand.
  @override
  String turnOn() => 'Sony TV is on';
  @override
  String mute() => 'Sony TV muted';
}

class LGSpeaker implements Device {
  // ConcreteImplementor: a second device brand.
  @override
  String turnOn() => 'LG speaker is on';
  @override
  String mute() => 'LG speaker muted';
}

class BasicRemote {
  // Abstraction: delegates the power step to the Device implementor.
  final Device device;
  BasicRemote(this.device);
  void power() => print('[Bridge] ${device.turnOn()} (basic remote)');
}

class MuteRemote {
  // RefinedAbstraction: extends the remote, still delegating to Device.
  final Device device;
  MuteRemote(this.device);
  void muteDevice() => print('[Bridge] ${device.mute()} (mute remote)');
}

void main() {
  // Client pairs any remote with any brand through the bridge.
  BasicRemote(SonyTV()).power();
  MuteRemote(LGSpeaker()).muteDevice();
}
