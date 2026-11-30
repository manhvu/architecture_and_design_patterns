package main

import "fmt"

// Implementor = Device. ConcreteImplementors = SonyTV, LGSpeaker.
// Abstraction = BasicRemote. RefinedAbstraction = MuteRemote.
type Device interface {
	// Implementor: the shared brand contract.
	TurnOn() string
	Mute() string
}

// SonyTV is a ConcreteImplementor: one device brand.
type SonyTV struct{}

func (SonyTV) TurnOn() string { return "Sony TV is on" }
func (SonyTV) Mute() string   { return "Sony TV muted" }

// LGSpeaker is a ConcreteImplementor: a second device brand.
type LGSpeaker struct{}

func (LGSpeaker) TurnOn() string { return "LG speaker is on" }
func (LGSpeaker) Mute() string   { return "LG speaker muted" }

// BasicRemote is the Abstraction: delegates to the Device implementor.
type BasicRemote struct{ Device Device }

func (r BasicRemote) Power() {
	fmt.Printf("[Bridge] %s (basic remote)\n", r.Device.TurnOn())
}

// MuteRemote is the RefinedAbstraction: extends the remote, still delegating.
type MuteRemote struct{ Device Device }

func (r MuteRemote) MuteDevice() {
	fmt.Printf("[Bridge] %s (mute remote)\n", r.Device.Mute())
}

func main() {
	// Client pairs any remote with any brand through the bridge.
	BasicRemote{SonyTV{}}.Power()
	MuteRemote{LGSpeaker{}}.MuteDevice()
}
