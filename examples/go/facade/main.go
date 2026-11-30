package main

import "fmt"

// Subsystems = Lights, Screen, Sound. Facade = HomeTheater.StartMovie.
// Client (Viewer) calls the one Facade step instead of three devices.
type Lights struct{}

// Dim is a Subsystem step: knows only how to dim itself.
func (Lights) Dim() string { return "[Facade] Lights dimmed" }

type Screen struct{}

// Lower is a Subsystem step: knows only how to lower itself.
func (Screen) Lower() string { return "[Facade] Screen lowered" }

type Sound struct{}

// Play is a Subsystem step: knows only how to play picture with sound.
func (Sound) Play() string { return "[Facade] Playing movie with picture and sound" }

// HomeTheater is the Facade: owns the dim -> lower -> play order.
type HomeTheater struct {
	Lights Lights
	Screen Screen
	Sound  Sound
}

func (h HomeTheater) StartMovie() {
	fmt.Println(h.Lights.Dim())
	fmt.Println(h.Screen.Lower())
	fmt.Println(h.Sound.Play())
}

func main() {
	// Client: one call runs the whole movie-night routine.
	HomeTheater{}.StartMovie()
}
