import 'dart_throw.dart';

class Player {
  final String id;
  final String name;
  final int score;
  final List<DartThrow> throws; // Historique des tirs pour la fonction "Undo"

  Player({
    required this.id,
    required this.name,
    required this.score,
    this.throws = const [], // Liste vide par défaut
  });

  // La méthode copyWith est essentielle pour l'immutabilité avec Riverpod.
  // Elle permet de cloner un joueur en modifiant seulement certains paramètres.
  Player copyWith({
    String? id,
    String? name,
    int? score,
    List<DartThrow>? throws,
  }) {
    return Player(
      id: id ?? this.id,
      name: name ?? this.name,
      score: score ?? this.score,
      throws: throws ?? this.throws,
    );
  }

  // Petit bonus : une méthode pour savoir combien de fléchettes le joueur a lancé ce tour-ci.
  // Utile pour afficher les icônes de fléchettes à l'écran.
  int get throwsThisTurn => throws.length % 3;
}