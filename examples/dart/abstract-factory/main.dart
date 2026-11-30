// Abstract factory builds matching family; client uses abstract roles.
abstract class Button { String render(); }
abstract class Checkbox { String render(); }
class LightButton implements Button {
  String render() => '[Abstract-Factory] Light: button rendered';
}
class LightCheckbox implements Checkbox {
  String render() => '[Abstract-Factory] Light: checkbox rendered';
}
class DarkButton implements Button {
  String render() => '[Abstract-Factory] Dark: button rendered';
}
class DarkCheckbox implements Checkbox {
  String render() => '[Abstract-Factory] Dark: checkbox rendered';
}
abstract class ThemeFactory { Button button(); Checkbox checkbox(); }
class LightFactory implements ThemeFactory {
  Button button() => LightButton(); Checkbox checkbox() => LightCheckbox();
}
class DarkFactory implements ThemeFactory {
  Button button() => DarkButton(); Checkbox checkbox() => DarkCheckbox();
}
void render(ThemeFactory f) {
  print(f.button().render());
  print(f.checkbox().render());
}
void main() {
  render(LightFactory());
  render(DarkFactory());
}
