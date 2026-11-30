package main

import "fmt"

// Abstract factory builds matching family.
type Button interface{ Render() string }
type Checkbox interface{ Render() string }
type LightButton struct{}
func (LightButton) Render() string { return "[Abstract-Factory] Light: button rendered" }
type LightCheckbox struct{}
func (LightCheckbox) Render() string { return "[Abstract-Factory] Light: checkbox rendered" }
type DarkButton struct{}
func (DarkButton) Render() string { return "[Abstract-Factory] Dark: button rendered" }
type DarkCheckbox struct{}
func (DarkCheckbox) Render() string { return "[Abstract-Factory] Dark: checkbox rendered" }
type ThemeFactory interface {
	Button() Button
	Checkbox() Checkbox
}
type LightFactory struct{}
func (LightFactory) Button() Button     { return LightButton{} }
func (LightFactory) Checkbox() Checkbox { return LightCheckbox{} }
type DarkFactory struct{}
func (DarkFactory) Button() Button     { return DarkButton{} }
func (DarkFactory) Checkbox() Checkbox { return DarkCheckbox{} }
func render(f ThemeFactory) {
	fmt.Println(f.Button().Render())
	fmt.Println(f.Checkbox().Render())
}
func main() {
	render(LightFactory{})
	render(DarkFactory{})
}
