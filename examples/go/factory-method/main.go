package main

import "fmt"

// Creator owns alert flow; concrete creators pick product.
type Sender interface{ Send(msg string) string }
type EmailSender struct{}
func (EmailSender) Send(m string) string { return "[Factory-Method] Email sent via SMTP: " + m }
type SmsSender struct{}
func (SmsSender) Send(m string) string { return "[Factory-Method] SMS sent via carrier: " + m }
type Creator interface{ Create() Sender }
type EmailCreator struct{}
func (EmailCreator) Create() Sender { return EmailSender{} }
type SmsCreator struct{}
func (SmsCreator) Create() Sender { return SmsSender{} }
func alert(c Creator, m string) { fmt.Println(c.Create().Send(m)) }
func main() {
	alert(EmailCreator{}, "hello")
	alert(SmsCreator{}, "hello")
}
