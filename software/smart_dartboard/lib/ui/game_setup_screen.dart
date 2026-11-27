import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../controllers/game_controller.dart';
import '../main.dart';
import '../models/game_state.dart';
import 'dartboard_theme.dart';

class GameSetupScreen extends ConsumerStatefulWidget {
  const GameSetupScreen({
    super.key,
    this.initialPlayerNames = const [],
    this.initialScore = 501,
  });

  final List<String> initialPlayerNames;
  final int initialScore;

  @override
  ConsumerState<GameSetupScreen> createState() => _GameSetupScreenState();
}

class _GameSetupScreenState extends ConsumerState<GameSetupScreen> {
  late int _selectedScore = widget.initialScore;
  late final List<String> _playerNames = List.of(widget.initialPlayerNames);
  final TextEditingController _nameController = TextEditingController();

  void _addPlayer() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    setState(() => _playerNames.add(name));
    _nameController.clear();
  }

  void _removePlayer(int index) {
    setState(() => _playerNames.removeAt(index));
  }

  void _startGame() {
    ref
        .read(gameControllerProvider.notifier)
        .startNewMatch(
          playerNames: _playerNames,
          startingScore: _selectedScore,
        );

    Navigator.of(context)
        .pushReplacement(MaterialPageRoute(builder: (_) => const GameScreen()));
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const DartboardWordmark()),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              children: [
                const Text(
                  'Configuration de la Partie',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 22),
                const Text('Mode de jeu', style: _sectionTitle),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    for (final score in [301, 501, 701])
                      Expanded(
                        child: _ScoreOption(
                          label: '$score',
                          selected: score == _selectedScore,
                          onTap: () => setState(() => _selectedScore = score),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                _ScoreOption(
                  label: GameState.freePlayLabel,
                  fontSize: 16,
                  selected: _selectedScore == GameState.freePlayStartingScore,
                  onTap: () => setState(
                    () => _selectedScore = GameState.freePlayStartingScore,
                  ),
                ),
                const SizedBox(height: 28),
                Row(
                  spacing: 8,
                  children: [
                    const Expanded(
                      child: Text('Joueurs', style: _sectionTitle),
                    ),
                    Text(
                      '${_playerNames.length}',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (_playerNames.isNotEmpty)
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: colors.error,
                        ),
                        onPressed: () => setState(_playerNames.clear),
                        child: const Text('Tout vider'),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: Border.all(color: colors.outlineVariant),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          spacing: 8,
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _nameController,
                                textInputAction: TextInputAction.done,
                                textCapitalization: TextCapitalization.words,
                                decoration: const InputDecoration(
                                  hintText: 'Nom du joueur',
                                  isDense: true,
                                ),
                                onSubmitted: (_) => _addPlayer(),
                              ),
                            ),
                            ValueListenableBuilder<TextEditingValue>(
                              valueListenable: _nameController,
                              builder: (context, value, child) =>
                                  OutlinedButton(
                                    onPressed: value.text.trim().isEmpty
                                        ? null
                                        : _addPlayer,
                                    child: child,
                                  ),
                              child: const Text('Ajouter'),
                            ),
                          ],
                        ),
                        if (_playerNames.isEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(4, 14, 4, 4),
                            child: Text(
                              'Ajoute au moins un joueur pour lancer le match.',
                              style: TextStyle(
                                color: colors.onSurfaceVariant,
                                height: 1.35,
                              ),
                            ),
                          ),
                        for (final (index, name) in _playerNames.indexed) ...[
                          const Divider(height: 12),
                          ListTile(
                            contentPadding: const EdgeInsets.only(left: 4),
                            leading: CircleAvatar(
                              radius: 15,
                              backgroundColor: colors.surfaceContainerHighest,
                              foregroundColor: colors.onSurface,
                              child: Text('${index + 1}'),
                            ),
                            title: Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            trailing: IconButton(
                              tooltip: 'Supprimer $name',
                              icon: const Icon(Icons.close, size: 19),
                              onPressed: () => _removePlayer(index),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: Align(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(minimumSize: const Size(0, 54)),
                icon: const Icon(Icons.play_arrow_rounded, size: 24),
                label: const Text('Lancer le Match'),
                onPressed: _playerNames.isEmpty ? null : _startGame,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const _sectionTitle = TextStyle(fontSize: 18, fontWeight: FontWeight.w800);

class _ScoreOption extends StatelessWidget {
  const _ScoreOption({
    required this.label,
    required this.selected,
    required this.onTap,
    this.fontSize = 22,
  });

  final String label;
  final double fontSize;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(12);

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.primaryContainer : colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: selected ? colors.primary : colors.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: selected
                      ? colors.onPrimaryContainer
                      : colors.onSurface,
                  fontSize: fontSize,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
