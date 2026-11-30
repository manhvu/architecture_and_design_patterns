// Creator owns alert flow; Concrete creators pick product.
// Products EmailSender/SmsSender share send().
abstract class Sender { String send(String msg); }
class EmailSender implements Sender {
  String send(String msg) => '[Factory-Method] Email sent via SMTP: $msg';
}
class SmsSender implements Sender {
  String send(String msg) => '[Factory-Method] SMS sent via carrier: $msg';
}
abstract class NotifierCreator { Sender create(); void alert(String m) => print(create().send(m)); }
class EmailCreator extends NotifierCreator { Sender create() => EmailSender(); }
class SmsCreator extends NotifierCreator { Sender create() => SmsSender(); }
void main() {
  EmailCreator().alert('hello');
  SmsCreator().alert('hello');
}
