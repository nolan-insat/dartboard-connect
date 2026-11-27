import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'controllers/game_controller.dart';
import 'models/dartboard_geometry.dart';
import 'services/mock_dartboard_service.dart';
import 'services/serial_dartboard_service.dart';
import 'ui/dartboard_theme.dart';
import 'ui/dartboard_widget.dart';
import 'ui/game_setup_screen.dart';
import 'ui/player_scoreboard.dart';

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
      theme: buildDartboardTheme(Brightness.light),
      darkTheme: buildDartboardTheme(Brightness.dark),
      themeMode: ThemeMode.system,
      home: const GameSetupScreen(),
    );
  }
}

class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key});

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final MockDartboardService _mockService = MockDartboardService();
  final SerialDartboardService _serialService = SerialDartboardService();
  final List<StreamSubscription<String>> _subscriptions = [];

  String? _selectedPort;
  List<String> _availablePorts = [];
  bool _connectionFailed = false;
  bool _showSimulator = true;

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
      _connectionFailed = false;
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

        final hit = DartboardGeometry.calculateThrow(x, y);
        ref.read(gameControllerProvider.notifier).processThrow(hit);
      } catch (e) {
        debugPrint("Erreur parsing: $e");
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

  void _confirmReturnToSetup(BuildContext context) {
    final gameState = ref.read(gameControllerProvider);

    void openSetup() {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => GameSetupScreen(
            initialPlayerNames: gameState.players
                .map((player) => player.name)
                .toList(),
            initialScore: gameState.startingScore,
          ),
        ),
      );
    }

    if (gameState.isGameOver) {
      openSetup();
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Retour à la configuration ?'),
        content: const Text(
          'Quitter la partie en cours pour changer les joueurs ou le mode de jeu ?',
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(ctx).colorScheme.onSurface,
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: dialogConfirmStyle(ctx, destructive: true),
            onPressed: () {
              Navigator.pop(ctx);
              openSetup();
            },
            child: const Text('Quitter le match'),
          ),
        ],
      ),
    );
  }

  void _confirmReplayMatch(BuildContext context) {
    final gameState = ref.read(gameControllerProvider);

    if (gameState.isGameOver) {
      ref.read(gameControllerProvider.notifier).resetGame();
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Recommencer la manche ?'),
        content: const Text(
          'Rétablir le score de départ avec les mêmes joueurs ?',
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(ctx).colorScheme.onSurface,
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: dialogConfirmStyle(ctx),
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(gameControllerProvider.notifier).resetGame();
            },
            child: const Text('Recommencer'),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuDrawer(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isConnected = _selectedPort != null;
    final statusColor = isConnected
        ? colors.secondary
        : _connectionFailed
        ? colors.error
        : colors.onSurfaceVariant;

    return Drawer(
      width: 340,
      backgroundColor: colors.surfaceContainerLow,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Menu & Paramètres',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  tooltip: 'Fermer le menu',
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 20),
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    Row(
                      spacing: 8,
                      children: [
                        Icon(
                          Icons.usb_rounded,
                          size: 20,
                          color: colors.primary,
                        ),
                        const Expanded(
                          child: Text(
                            'Connexion cible STM32',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      spacing: 8,
                      children: [
                        Icon(Icons.circle, size: 8, color: statusColor),
                        Expanded(
                          child: Text(
                            isConnected
                                ? 'Cible connectée'
                                : _connectionFailed
                                ? 'Connexion impossible'
                                : 'Aucune cible connectée',
                            style: TextStyle(fontSize: 13, color: statusColor),
                          ),
                        ),
                      ],
                    ),
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Port série USB',
                        contentPadding: EdgeInsets.symmetric(horizontal: 12),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedPort,
                          isExpanded: true,
                          dropdownColor: colors.surfaceContainerHighest,
                          hint: Text(
                            _availablePorts.isEmpty
                                ? 'Aucun port détecté'
                                : 'Choisir un port',
                            style: const TextStyle(fontSize: 13),
                          ),
                          items: [
                            for (final port in _availablePorts)
                              DropdownMenuItem(
                                value: port,
                                child: Text(
                                  port,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                          ],
                          onChanged: _availablePorts.isEmpty
                              ? null
                              : (port) {
                                  if (port == null) return;
                                  final connected = _serialService.connect(
                                    port,
                                  );
                                  setState(() {
                                    _selectedPort = connected ? port : null;
                                    _connectionFailed = !connected;
                                  });
                                },
                        ),
                      ),
                    ),
                    Row(
                      spacing: 8,
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                            ),
                            icon: const Icon(Icons.refresh, size: 18),
                            label: const Text(
                              'Actualiser les ports',
                              textAlign: TextAlign.center,
                            ),
                            onPressed: _refreshPorts,
                          ),
                        ),
                        if (isConnected)
                          IconButton(
                            tooltip: 'Déconnecter le STM32',
                            icon: Icon(Icons.link_off, color: colors.error),
                            onPressed: () {
                              _serialService.disconnect();
                              setState(() => _selectedPort = null);
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              tileColor: colors.surface,
              title: const Text('Afficher le simulateur'),
              subtitle: const Text('Boutons de test en bas d’écran'),
              value: _showSimulator,
              onChanged: (value) => setState(() => _showSimulator = value),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGameControls(BuildContext context, {required bool isGameOver}) {
    final colors = Theme.of(context).colorScheme;
    final controller = ref.read(gameControllerProvider.notifier);
    final simulatorStyle = ElevatedButton.styleFrom(
      backgroundColor: colors.surfaceContainerHighest,
      foregroundColor: colors.onSurfaceVariant,
      side: BorderSide(color: colors.outline),
    );
    ButtonStyle actionStyle(Color accent, {bool filled = false}) {
      final outline = filled && colors.brightness == Brightness.light
          ? Color.alphaBlend(dartboardInk.withValues(alpha: 0.5), accent)
          : accent;
      return OutlinedButton.styleFrom(
        backgroundColor: filled ? accent : accent.withValues(alpha: 0.13),
        foregroundColor: filled ? dartboardInk : accent,
        disabledBackgroundColor: colors.surfaceContainerHighest,
        disabledForegroundColor: colors.onSurfaceVariant,
        padding: const EdgeInsets.symmetric(horizontal: 8),
      ).copyWith(
        side: WidgetStateBorderSide.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.disabled)
                ? colors.outline
                : outline,
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_showSimulator)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Row(
                  spacing: 8,
                  children: [
                    ElevatedButton(
                      style: simulatorStyle,
                      onPressed: () => _mockService.simulateHit(0, 0),
                      child: const Text('Bull (50)'),
                    ),
                    ElevatedButton(
                      style: simulatorStyle,
                      onPressed: () => _mockService.simulateHit(10, 102),
                      child: const Text('T20 (60)'),
                    ),
                    ElevatedButton(
                      style: simulatorStyle,
                      onPressed: () => _mockService.simulateHit(0, 166),
                      child: const Text('D20 (40)'),
                    ),
                    ElevatedButton(
                      style: simulatorStyle,
                      onPressed: () => _mockService.simulateHit(0, 80),
                      child: const Text('S20 (20)'),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Column(
                children: [
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: actionStyle(dartboardOrange, filled: true),
                          icon: const Icon(Icons.undo_rounded, size: 17),
                          onPressed: controller.undoLastThrow,
                          label: const Text('Annuler'),
                        ),
                      ),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: actionStyle(dartboardRed, filled: true),
                          icon: const Icon(Icons.close_rounded, size: 17),
                          onPressed: isGameOver
                              ? null
                              : controller.registerMiss,
                          label: const Text(
                            'Tir manqué',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: actionStyle(colors.secondary),
                          icon: const Icon(Icons.replay_rounded, size: 17),
                          onPressed: () => _confirmReplayMatch(context),
                          label: const Text(
                            'Recommencer',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: actionStyle(colors.tertiary),
                          icon: const Icon(Icons.settings_outlined, size: 17),
                          onPressed: () => _confirmReturnToSetup(context),
                          label: const Text(
                            'Configuration',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final gameState = ref.watch(gameControllerProvider);
    final activePlayer = gameState.players[gameState.currentPlayerIndex];

    return Scaffold(
      key: _scaffoldKey,
      endDrawer: _buildMenuDrawer(context),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Row(
          spacing: 8,
          children: [
            const Expanded(child: DartboardWordmark()),
            Semantics(
              label: 'Mode ${gameState.modeLabel}',
              excludeSemantics: true,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: colors.outline),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  child: Text(
                    gameState.modeLabel,
                    style: TextStyle(
                      color: colors.primary,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.menu),
            tooltip: 'Ouvrir le menu',
            onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
          ),
        ],
      ),
      bottomNavigationBar: _buildGameControls(
        context,
        isGameOver: gameState.isGameOver,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) => Column(
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: constraints.maxHeight * 0.4,
              ),
              child: PlayerScoreboard(gameState: gameState),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final boardSize = math.max(
                    0.0,
                    math.min(constraints.maxWidth, constraints.maxHeight) - 24,
                  );
                  return Center(
                    child: DartboardWidget(
                      turnThrows: activePlayer.turnThrows,
                      size: boardSize,
                    ),
                  );
                },
              ),
            ),
            if (gameState.isGameOver)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                color: colors.secondaryContainer,
                child: Text(
                  '${activePlayer.name} REMPORTE LE MATCH !',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.onSecondaryContainer,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
