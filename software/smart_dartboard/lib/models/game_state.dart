import 'player.dart';

class GameState {
  static const freePlayStartingScore = 0;
  static const freePlayLabel = 'Jeu libre';

  final List<Player> players;
  final int currentPlayerIndex;
  final int startingScore;
  final bool isGameOver;

  GameState({
    required this.players,
    required this.currentPlayerIndex,
    required this.startingScore,
    this.isGameOver = false,
  });

  bool get isFreePlay => startingScore == freePlayStartingScore;

  String get modeLabel => isFreePlay ? freePlayLabel : '$startingScore';

  GameState copyWith({
    List<Player>? players,
    int? currentPlayerIndex,
    int? startingScore,
    bool? isGameOver,
  }) {
    return GameState(
      players: players ?? this.players,
      currentPlayerIndex: currentPlayerIndex ?? this.currentPlayerIndex,
      startingScore: startingScore ?? this.startingScore,
      isGameOver: isGameOver ?? this.isGameOver,
    );
  }

  GameState clone() {
    return GameState(
      players: players.map((p) => p.clone()).toList(),
      currentPlayerIndex: currentPlayerIndex,
      startingScore: startingScore,
      isGameOver: isGameOver,
    );
  }
}
