import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/game_state.dart';
import '../models/player.dart';
import '../models/dart_throw.dart';

// Déclaration moderne du NotifierProvider
final gameControllerProvider = NotifierProvider<GameController, GameState>(() {
  return GameController();
});

class GameController extends Notifier<GameState> {
  // L'état initial se définit désormais dans build() au lieu du constructeur
  @override
  GameState build() {
    return GameState(
      players: [
        Player(id: '1', name: 'Joueur 1', score: 501),
        Player(id: '2', name: 'Joueur 2', score: 501),
      ],
    );
  }

  void processThrow(DartThrow hit) {
    if (state.isGameOver) return;

    final player = state.currentPlayer;
    final int newScore = player.score - hit.score;

    // RÈGLES DU X01 : Gestion du Bust (score < 0, ou score = 1, ou clôture sans double)
    bool isBust = newScore < 0 || newScore == 1 || (newScore == 0 && hit.multiplier != 2);

    if (isBust) {
      _handleBust(player);
      return;
    }

    // Le tir est valide, on l'ajoute à l'historique et on met à jour le score
    final updatedPlayer = player.copyWith(
      score: newScore,
      throws: [...player.throws, hit],
    );

    _updatePlayerAndTurn(updatedPlayer);

    // Vérification de la victoire
    if (newScore == 0) {
      state = state.copyWith(isGameOver: true);
    }
  }

  void _handleBust(Player player) {
    int throwsThisTurn = player.throws.length % 3;

    List<DartThrow> newHistory = List.from(player.throws);
    int recoveredScore = player.score;

    for (int i = 0; i < throwsThisTurn; i++) {
      final lastThrow = newHistory.removeLast();
      recoveredScore += lastThrow.score;
    }

    final bustPlayer = player.copyWith(
      score: recoveredScore,
      throws: [
        ...newHistory,
        DartThrow(sector: 0, multiplier: 0),
        DartThrow(sector: 0, multiplier: 0),
        DartThrow(sector: 0, multiplier: 0)
      ],
    );

    _updatePlayerAndTurn(bustPlayer);
  }

  void _updatePlayerAndTurn(Player updatedPlayer) {
    List<Player> newPlayers = List.from(state.players);
    newPlayers[state.currentPlayerIndex] = updatedPlayer;

    int nextPlayerIndex = state.currentPlayerIndex;
    if (updatedPlayer.throws.length % 3 == 0 && updatedPlayer.score > 0) {
      nextPlayerIndex = (state.currentPlayerIndex + 1) % state.players.length;
    }

    state = state.copyWith(
      players: newPlayers,
      currentPlayerIndex: nextPlayerIndex,
    );
  }

  void undoLastThrow() {
    if (state.isGameOver) {
      state = state.copyWith(isGameOver: false);
    }

    int targetPlayerIndex = state.currentPlayerIndex;
    Player targetPlayer = state.players[targetPlayerIndex];

    if (targetPlayer.throws.isEmpty || targetPlayer.throws.length % 3 == 0) {
      targetPlayerIndex = (state.currentPlayerIndex - 1 + state.players.length) % state.players.length;
      targetPlayer = state.players[targetPlayerIndex];
    }

    if (targetPlayer.throws.isEmpty) return;

    List<DartThrow> newHistory = List.from(targetPlayer.throws);
    final lastThrow = newHistory.removeLast();

    final restoredPlayer = targetPlayer.copyWith(
      score: targetPlayer.score + lastThrow.score,
      throws: newHistory,
    );

    List<Player> newPlayers = List.from(state.players);
    newPlayers[targetPlayerIndex] = restoredPlayer;

    state = state.copyWith(
      players: newPlayers,
      currentPlayerIndex: targetPlayerIndex,
    );
  }
}