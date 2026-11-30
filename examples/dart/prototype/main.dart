// Prototype: clone base then tweak; clones stay independent.
class Goblin {
  int hp; int speed;
  Goblin(this.hp, this.speed);
  Goblin clone() => Goblin(hp, speed);
}
void main() {
  final base = Goblin(100, 10);
  final fast = base.clone()..speed = 16;
  final strong = base.clone()..hp = 140;
  print('[Prototype] Base goblin hp=${base.hp} speed=${base.speed}');
  print('[Prototype] Fast clone hp=${fast.hp} speed=${fast.speed}');
  print('[Prototype] Strong clone hp=${strong.hp} speed=${strong.speed}');
}
