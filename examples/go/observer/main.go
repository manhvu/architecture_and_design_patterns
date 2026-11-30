package main

import "fmt"

// Subject = Order (holds subscribers, broadcasts). Observers = Email, SMS.
type Observer interface {
	Update(status string)
}

type Email struct{}

func (Email) Update(status string) {
	fmt.Printf("[Observer] Email notified: %s\n", status)
}

type Sms struct{}

func (Sms) Update(status string) {
	fmt.Printf("[Observer] SMS notified: %s\n", status)
}

type Order struct{ observers []Observer }

func (o *Order) Subscribe(obs Observer) { o.observers = append(o.observers, obs) }

// Subject: one status change reaches every subscriber.
func (o *Order) SetStatus(status string) {
	fmt.Printf("[Observer] Order #42 %s\n", status)
	for _, obs := range o.observers {
		obs.Update("Order #42 " + status)
	}
}

func main() {
	order := &Order{}
	order.Subscribe(Email{})
	order.Subscribe(Sms{})
	order.SetStatus("shipped")
}
