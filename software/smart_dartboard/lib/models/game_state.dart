import 'player.dart';

class GameState {
  final List<Player> players;
  final int currentPlayerIndex;
  final bool isGameOver;

  GameState({
    required this.players,
    this.currentPlayerIndex = 0,
    this.isGameOver = false,
  });

  // Raccourci pour obtenir le joueur actuel
  Player get currentPlayer => players[currentPlayerIndex];

  GameState copyWith({
    List<Player>? players,
    int? currentPlayerIndex,
    bool? isGameOver,
  }) {
    return GameState(
      players: players ?? this.players,
      currentPlayerIndex: currentPlayerIndex ?? this.currentPlayerIndex,
      isGameOver: isGameOver ?? this.isGameOver,
    );
  }
}