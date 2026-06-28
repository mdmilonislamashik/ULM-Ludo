// lib/models/player_model.dart
class Player {
  final String id;
  final String name;
  int position;
  final String color;

  Player({
    required this.id,
    required this.name,
    this.position = 0,
    required this.color,
  });
}
