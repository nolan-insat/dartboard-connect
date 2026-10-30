import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'controllers/game_controller.dart';
import 'models/dartboard_geometry.dart';
import 'models/player.dart';
import 'services/checkout_assistant.dart';
import 'services/mock_dartboard_service.dart';
import 'services/serial_dartboard_service.dart';
import 'ui/dartboard_widget.dart';

void main() {
  runApp(const ProviderScope(child: DartboardApp()));
}

class DartboardApp extends StatelessWidget {
  const DartboardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Dartboard',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF1E1E1E),
      ),
      home: const GameScreen(),
    );
  }
}

class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key});

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen> {
  final MockDartboardService _mockService = MockDartboardService();
  final SerialDartboardService _serialService = SerialDartboardService();
  final List<StreamSubscription<String>> _subscriptions = [];

  double? _lastHitX;
  double? _lastHitY;
  String? _selectedPort;
  List<String> _availablePorts = [];

  @override
  void initState() {
    super.initState();
    _refreshPorts();
    _subscriptions.add(_mockService.incomingData.listen(_handleIncomingData));
    _subscriptions.add(_serialService.incomingData.listen(_handleIncomingData));
  }

 void _refreshPorts() {
    setState(() {
      _availablePorts = SerialDartboardService.getAvailablePorts();
      if (_selectedPort != null && !_availablePorts.contains(_selectedPort)) {
        _serialService.disconnect();
        _selectedPort = null;
      }
    });
  }

  void _handleIncomingData(String message) {
    if (message.startsWith("HIT:")) {
      try {
        final cleanData = message.replaceAll("HIT:", "").trim();
        final parts = cleanData.split(",");

        final double x = double.parse(parts[0]);
        final double y = double.parse(parts[1]);

        setState(() {
          _lastHitX = x;
          _lastHitY = y;
        });

        final hit = DartboardGeometry.calculateThrow(x, y);
        ref.read(gameControllerProvider.notifier).processThrow(hit);
      } catch (e) {
        print("Erreur lors du parsing des coordonnées : $e");
      }
    }
  }

  @override
  void dispose() {
    for (final sub in _subscriptions) {
      sub.cancel();
    }
    _mockService.dispose();
    _serialService.dispose();
    super.dispose();
  }

  Widget _buildPlayerCard(Player player, bool isActive) {
    final int throwsLeft = 3 - player.throwsThisTurn;
    final List<String>? checkout =
        CheckoutAssistant.getSuggestion(player.score, throwsLeft);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isActive ? Colors.blue.withOpacity(0.15) : Colors.transparent,
        border: Border.all(
          color: isActive ? Colors.blue : Colors.grey.shade800,
          width: isActive ? 3 : 1,
        ),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            player.name,
            style: TextStyle(
              fontSize: 24,
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            player.score.toString(),
            style: const TextStyle(
              fontSize: 80,
              fontWeight: FontWeight.bold,
              fontFamily: 'Courier',
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: List.generate(3, (i) {
              bool thrown = i < player.throwsThisTurn;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Icon(
                  thrown ? Icons.circle : Icons.circle_outlined,
                  size: 18,
                  color: thrown ? Colors.white : Colors.grey,
                ),
              );
            }),
          ),
          if (isActive && checkout != null)
            Container(
              margin: const EdgeInsets.only(top: 15),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber),
              ),
              child: Text(
                "Checkout: ${checkout.join(' - ')}",
                style: const TextStyle(
                  color: Colors.amber,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gameState = ref.watch(gameControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cible Connectée - Mode 501'),
        actions: [
          // Bouton pour rafraîchir la détection des périphériques USB
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Rafraîchir les ports USB',
            onPressed: _refreshPorts,
          ),
          // Sélecteur de port USB / STM32
          DropdownButton<String>(
            value: _selectedPort,
            hint: const Text('Sélectionner STM32', style: TextStyle(color: Colors.white70)),
            dropdownColor: const Color(0xFF2C2C2C),
            items: _availablePorts.map((port) {
              return DropdownMenuItem(
                value: port,
                child: Text(port, style: const TextStyle(fontSize: 12)),
              );
            }).toList(),
            onChanged: (port) {
              if (port != null) {
                setState(() => _selectedPort = port);
                _serialService.connect(port); // Connecte uniquement au clic utilisateur
              }
            },
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.undo),
            tooltip: 'Annuler le dernier tir (Undo)',
            onPressed: () => ref.read(gameControllerProvider.notifier).undoLastThrow(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Affichage : Joueur 1 - Cible - Joueur 2
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildPlayerCard(
                  gameState.players[0],
                  gameState.currentPlayerIndex == 0,
                ),
                DartboardWidget(
                  lastHitX: _lastHitX,
                  lastHitY: _lastHitY,
                  size: 280,
                ),
                _buildPlayerCard(
                  gameState.players[1],
                  gameState.currentPlayerIndex == 1,
                ),
              ],
            ),
          ),

          // Message de victoire
          if (gameState.isGameOver)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              color: Colors.green,
              child: const Center(
                child: Text(
                  "GAME SHOT AND THE MATCH !",
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
              ),
            ),

          // Panneau de simulation pour tests
          Container(
            padding: const EdgeInsets.all(20),
            color: const Color(0xFF141414),
            child: Column(
              children: [
                const Text(
                  "Simulateur de tirs STM32",
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    ElevatedButton(
                      onPressed: () => _mockService.simulateHit(0, 0),
                      child: const Text('Bullseye (50)'),
                    ),
                    ElevatedButton(
                      onPressed: () => _mockService.simulateHit(10, 102),
                      child: const Text('Triple 20 (60)'),
                    ),
                    ElevatedButton(
                      onPressed: () => _mockService.simulateHit(0, 166),
                      child: const Text('Double 20 (40)'),
                    ),
                    ElevatedButton(
                      onPressed: () => _mockService.simulateHit(0, 80),
                      child: const Text('Simple 20 (20)'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}