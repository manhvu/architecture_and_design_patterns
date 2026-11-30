# Abstraction = Remote. RefinedAbstraction = MuteRemote.
# Implementor = Device contract. ConcreteImplementors = SonyTV, LGSpeaker.
defmodule SonyTV do
  # ConcreteImplementor: one device brand.
  def turn_on, do: "Sony TV is on"
  def mute, do: "Sony TV muted"
end

defmodule LGSpeaker do
  # ConcreteImplementor: a second device brand.
  def turn_on, do: "LG speaker is on"
  def mute, do: "LG speaker muted"
end

defmodule BasicRemote do
  # Abstraction: delegates the power step to the Device implementor.
  def power(device) do
    "[Bridge] #{device.turn_on()} (basic remote)"
  end
end

defmodule MuteRemote do
  # RefinedAbstraction: extends the remote, still delegating to Device.
  def mute(device) do
    "[Bridge] #{device.mute()} (mute remote)"
  end
end

# Client pairs any remote with any brand through the bridge.
IO.puts(BasicRemote.power(SonyTV))
IO.puts(MuteRemote.mute(LGSpeaker))
