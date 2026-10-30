import 'dart:async';
import 'dartboard_service.dart';

class MockDartboardService implements DartboardService {
  // broadcast() permet à plusieurs écrans d'écouter le même flux
  final _controller = StreamController<String>.broadcast();

  @override
  Stream<String> get incomingData => _controller.stream;

  // Fonction pour simuler un impact physique (Bouton de test)
  void simulateHit(double x, double y) {
    // Formate la chaîne exactement comme le fera le développeur STM32
    final message = "HIT:${x.toStringAsFixed(2)},${y.toStringAsFixed(2)}\n";
    print("Tir simulé généré : $message"); // Log console
    _controller.add(message); // Pousse la donnée dans le flux
  }

  // À appeler quand l'application se ferme pour éviter les fuites mémoire
  void dispose() {
    _controller.close();
  }
}