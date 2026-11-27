import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/game_state.dart';
import '../models/player.dart';
import '../services/checkout_assistant.dart';

class PlayerScoreboard extends StatelessWidget {
  const PlayerScoreboard({super.key, required this.gameState});

  final GameState gameState;

  @override
  Widget build(BuildContext context) {
    final players = gameState.players;
    final activeIndex = gameState.currentPlayerIndex;
    final activePlayer = players[activeIndex];
    final checkout = gameState.isFreePlay || activePlayer.throwsThisTurn >= 3
        ? null
        : CheckoutAssistant.getSuggestion(
            activePlayer.score,
            3 - activePlayer.throwsThisTurn,
          );
    final otherPlayers = [
      for (final (index, player) in players.indexed)
        if (index != activeIndex) player,
    ];
    const cardsPerRow = 3;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          if (players.length <= 2)
            for (final (index, player) in players.indexed)
              _PlayerCard(
                player: player,
                isActive: index == activeIndex,
                checkout: index == activeIndex ? checkout : null,
              )
          else ...[
            _PlayerCard(
              player: activePlayer,
              isActive: true,
              checkout: checkout,
            ),
            for (
              var start = 0;
              start < otherPlayers.length;
              start += cardsPerRow
            )
              Row(
                spacing: 8,
                children: [
                  for (var index = start; index < start + cardsPerRow; index++)
                    Expanded(
                      child: index < otherPlayers.length
                          ? _PlayerCard(
                              player: otherPlayers[index],
                              compact: true,
                            )
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}

class _PlayerCard extends StatelessWidget {
  const _PlayerCard({
    required this.player,
    this.isActive = false,
    this.compact = false,
    this.checkout,
  });

  final Player player;
  final bool isActive;
  final bool compact;
  final List<String>? checkout;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final playerDetails = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          spacing: 7,
          children: [
            if (isActive)
              Semantics(
                label: 'Joueur actif',
                child: Icon(Icons.circle, size: 7, color: colors.primary),
              ),
            Flexible(
              child: Text(
                player.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: compact ? 13 : 15,
                  fontWeight: FontWeight.w700,
                  color: isActive ? colors.primary : colors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            '${player.score}',
            style: TextStyle(
              fontSize: compact ? 25 : 43,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
              letterSpacing: compact ? -0.6 : -1.8,
              height: 1.06,
            ),
          ),
        ),
        if (checkout case final suggestion?)
          Text(
            suggestion.join(' - '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: colors.secondary, fontSize: 11),
          ),
      ],
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 11 : 14,
        vertical: compact ? 9 : 11,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        gradient: isActive
            ? LinearGradient(
                colors: [
                  Color.alphaBlend(
                    colors.primaryContainer.withValues(alpha: 0.12),
                    colors.surface,
                  ),
                  colors.surface,
                ],
              )
            : null,
        border: Border.all(
          color: isActive ? colors.primary : colors.outlineVariant,
        ),
        borderRadius: BorderRadius.circular(compact ? 12 : 16),
      ),
      child: compact
          ? playerDetails
          : LayoutBuilder(
              builder: (context, constraints) {
                final tileSize = math.min(52.0, constraints.maxWidth * 0.17);
                final throws = player.turnThrows;

                return Row(
                  spacing: 8,
                  children: [
                    Expanded(child: playerDetails),
                    for (var index = 0; index < 3; index++)
                      _ThrowTile(
                        size: tileSize,
                        index: index,
                        points: index < throws.length
                            ? (throws[index]?.points ?? 0)
                            : null,
                      ),
                  ],
                );
              },
            ),
    );
  }
}

class _ThrowTile extends StatelessWidget {
  const _ThrowTile({
    required this.size,
    required this.index,
    required this.points,
  });

  final double size;
  final int index;
  final int? points;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (text, spoken, foreground, background) = switch (points) {
      null => (
        '—',
        'à lancer',
        colors.onSurfaceVariant,
        colors.surfaceContainerLow,
      ),
      0 => ('x', 'manqué', colors.onErrorContainer, colors.errorContainer),
      final int value => (
        '$value',
        '$value points',
        colors.onSecondaryContainer,
        colors.secondaryContainer,
      ),
    };

    return Semantics(
      label: 'Tir ${index + 1}, $spoken',
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: background,
          border: points == null ? Border.all(color: colors.outline) : null,
          borderRadius: BorderRadius.circular(9),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            text,
            style: TextStyle(
              fontSize: points == null ? 16 : 26,
              fontWeight: FontWeight.w800,
              color: foreground,
            ),
          ),
        ),
      ),
    );
  }
}
