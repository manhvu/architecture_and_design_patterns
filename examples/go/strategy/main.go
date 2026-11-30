package main

import "fmt"

// Strategy = PayMethod interface. Context = Order delegates to it.
// Concrete strategies: CardPay, CashPay.
type PayMethod interface {
	Pay(amount int) string
}

type CardPay struct{}

func (CardPay) Pay(amount int) string {
	return fmt.Sprintf("[Strategy] Paying $%d by card (gateway approved)", amount)
}

type CashPay struct{}

func (CashPay) Pay(amount int) string {
	return fmt.Sprintf("[Strategy] Paying $%d by cash (drawer opened)", amount)
}

type Order struct {
	Method PayMethod
}

func (o Order) Checkout(amount int) {
	fmt.Println(o.Method.Pay(amount))
}

func main() {
	Order{CardPay{}}.Checkout(100)
	Order{CashPay{}}.Checkout(100)
}
