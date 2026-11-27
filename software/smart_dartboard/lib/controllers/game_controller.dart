import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/dart_throw.dart';
import '../models/game_state.dart';
import '../models/player.dart';

class GameController extends Notifier<GameState> {
  static const _turnChangeDelay = Duration(milliseconds: 1500);
  final List<GameState> _history = [];
  Timer? _turnChangeTimer;

  @override
  GameState build() {
    ref.onDispose(_cancelTurnChange);
    return GameState(
      players: [Player(id: '1', name: 'Joueur 1', score: 501)],
      currentPlayerIndex: 0,
      startingScore: 501,
    );
  }

  /// Démarre une nouvelle partie propre depuis l'écran de configuration
  void startNewMatch({
    required List<String> playerNames,
    required int startingScore,
  }) {
    _cancelTurnChange();
    _history.clear();
    final newPlayers = playerNames.asMap().entries.map((entry) {
      final cleanName = entry.value.trim();
      return Player(
        id: '${entry.key + 1}_${DateTime.now().millisecondsSinceEpoch}',
        name: cleanName.isEmpty ? 'Joueur ${entry.key + 1}' : cleanName,
        score: startingScore,
      );
    }).toList();

    state = GameState(
      players: newPlayers,
      currentPlayerIndex: 0,
      startingScore: startingScore,
      isGameOver: false,
    );
  }

  /// Ajoute un nouveau joueur à la partie en cours
  void addPlayer(String name) {
    if (name.trim().isEmpty) return;
    _finishPendingTurn();
    _history.clear();
    final newPlayer = Player(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name.trim(),
      score: state.startingScore,
    );
    state = state.copyWith(players: [...state.players, newPlayer]);
  }

  /// Supprime un joueur
  void removePlayer(String id) {
    if (state.players.length <= 1) return;
    _finishPendingTurn();
    _history.clear();
    final updatedPlayers = state.players.where((p) => p.id != id).toList();
    final newIndex = state.currentPlayerIndex >= updatedPlayers.length
        ? 0
        : state.currentPlayerIndex;

    state = state.copyWith(
      players: updatedPlayers,
      currentPlayerIndex: newIndex,
    );
  }

  /// Redémarre une nouvelle partie avec les mêmes joueurs ou un nouveau score de départ
  void resetGame({int? targetScore}) {
    _cancelTurnChange();
    _history.clear();
    final score = targetScore ?? state.startingScore;
    state = GameState(
      players: state.players
          .map((p) => Player(id: p.id, name: p.name, score: score))
          .toList(),
      currentPlayerIndex: 0,
      startingScore: score,
      isGameOver: false,
    );
  }

  /// Traite l'impact d'une fléchette
  void processThrow(DartThrow hit) => _recordThrow(hit);

  void registerMiss() => _recordThrow(null);

  void _recordThrow(DartThrow? hit) {
    if (state.isGameOver) return;

    // Un tir reçu pendant la pause lance le tour suivant immédiatement.
    _finishPendingTurn();
    _history.add(state.clone());

    final currentPlayers = [...state.players];
    final activePlayer = currentPlayers[state.currentPlayerIndex].clone();
    currentPlayers[state.currentPlayerIndex] = activePlayer;
    final points = hit?.points ?? 0;

    if (activePlayer.throwsThisTurn == 0) activePlayer.turnThrows.clear();
    activePlayer.turnThrows.add(hit);
    activePlayer.throwsThisTurn++;

    if (state.isFreePlay) {
      activePlayer.score += points;
    } else {
      final remainingScore = activePlayer.score - points;

      // Dépassement, reste de 1, ou zéro sans finir sur un double.
      if (remainingScore < 0 ||
          remainingScore == 1 ||
          (remainingScore == 0 && hit?.isDouble != true)) {
        activePlayer.score = activePlayer.turnStartScore;
        _completeTurn(currentPlayers, activePlayer);
        return;
      }

      activePlayer.score = remainingScore;
      if (remainingScore == 0) {
        state = state.copyWith(players: currentPlayers, isGameOver: true);
        return;
      }
    }

    if (activePlayer.throwsThisTurn == 3) {
      activePlayer.turnStartScore = activePlayer.score;
      _completeTurn(currentPlayers, activePlayer);
    } else {
      state = state.copyWith(players: currentPlayers);
    }
  }

  void undoLastThrow() {
    if (_history.isNotEmpty) {
      _cancelTurnChange();
      state = _history.removeLast();
    }
  }

  void _completeTurn(List<Player> players, Player activePlayer) {
    if (players.length > 1 && activePlayer.throwsThisTurn == 3) {
      _turnChangeTimer = Timer(_turnChangeDelay, _finishPendingTurn);
      state = state.copyWith(players: players);
    } else {
      _advancePlayer(players);
    }
  }

  void _finishPendingTurn() {
    if (_turnChangeTimer == null) return;
    _cancelTurnChange();
    _advancePlayer(state.players);
  }

  void _cancelTurnChange() {
    _turnChangeTimer?.cancel();
    _turnChangeTimer = null;
  }

  void _advancePlayer(List<Player> players) {
    final currentIndex = state.currentPlayerIndex;
    final nextIndex = (currentIndex + 1) % players.length;
    final updatedPlayers = [...players];
    updatedPlayers[currentIndex] = players[currentIndex].clone()
      ..throwsThisTurn = 0;
    if (nextIndex != currentIndex) {
      updatedPlayers[nextIndex] = players[nextIndex].clone()
        ..turnThrows.clear();
    }
    state = state.copyWith(
      players: updatedPlayers,
      currentPlayerIndex: nextIndex,
    );
  }
}

final gameControllerProvider = NotifierProvider<GameController, GameState>(
  GameController.new,
);
