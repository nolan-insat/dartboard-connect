import 'dart_throw.dart';

class Player {
  final String id;
  final String name;
  int score;
  int turnStartScore;
  int throwsThisTurn;
  final List<DartThrow?> turnThrows;

  Player({
    required this.id,
    required this.name,
    required this.score,
    int? turnStartScore,
    this.throwsThisTurn = 0,
    List<DartThrow?> turnThrows = const [],
  }) : turnStartScore = turnStartScore ?? score,
       turnThrows = List.of(turnThrows);

  Player clone() {
    return Player(
      id: id,
      name: name,
      score: score,
      turnStartScore: turnStartScore,
      throwsThisTurn: throwsThisTurn,
      turnThrows: turnThrows,
    );
  }
}
