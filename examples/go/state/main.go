package main

import "fmt"

// Context = Player (holds current State). States = Stopped/Playing/Paused.
type State interface {
	Name() string
	PressPlay() State
	PressPause() State
}

type Stopped struct{}

func (Stopped) Name() string         { return "Stopped" }
func (Stopped) PressPlay() State    { return Playing{} }
func (s Stopped) PressPause() State { return s }

type Playing struct{}

func (Playing) Name() string         { return "Playing" }
func (p Playing) PressPlay() State  { return p }
func (Playing) PressPause() State   { return Paused{} }

type Paused struct{}

func (Paused) Name() string        { return "Paused" }
func (Paused) PressPlay() State   { return Playing{} }
func (p Paused) PressPause() State { return p }

type Player struct{ state State }

func (p *Player) PressPlay() {
	next := p.state.PressPlay()
	fmt.Printf("[State] %s -> %s\n", p.state.Name(), next.Name())
	p.state = next
}

func (p *Player) PressPause() {
	next := p.state.PressPause()
	fmt.Printf("[State] %s -> %s\n", p.state.Name(), next.Name())
	p.state = next
}

func main() {
	player := &Player{state: Stopped{}}
	player.PressPlay()
	player.PressPause()
	player.PressPlay()
}
