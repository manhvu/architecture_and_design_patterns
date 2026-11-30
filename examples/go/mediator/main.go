package main

import "fmt"

// Mediator = ChatRoom routes everything. Colleagues = Users with no peer refs.
type ChatRoom struct{}

func (ChatRoom) Send(from, to string, text string) {
	fmt.Printf("[Mediator] %s -> %s via room: %s\n", from, to, text)
}

type User struct {
	Name string
	Room ChatRoom
}

func (u User) SendTo(to User, text string) {
	u.Room.Send(u.Name, to.Name, text)
}

func main() {
	room := ChatRoom{}
	alice := User{Name: "Alice", Room: room}
	bob := User{Name: "Bob", Room: room}
	alice.SendTo(bob, "Hi Bob!")
	bob.SendTo(alice, "Hi Alice!")
}
