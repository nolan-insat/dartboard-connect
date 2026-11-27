import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_dartboard/controllers/game_controller.dart';
import 'package:smart_dartboard/main.dart';
import 'package:smart_dartboard/models/dart_throw.dart';
import 'package:smart_dartboard/ui/dartboard_theme.dart';
import 'package:smart_dartboard/ui/dartboard_widget.dart';
import 'package:smart_dartboard/ui/player_scoreboard.dart';

const _screenWidth = 411.4;
const _cardSideMargin = 12.0;
const _fullCardWidth = _screenWidth - 2 * _cardSideMargin;

void main() {
  testWidgets('La configuration réutilise les joueurs et permet de les vider', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(_screenWidth, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: DartboardApp()));
    await _addNamedPlayer(tester, 'Camille');
    await _addNamedPlayer(tester, 'Alex');
    await tester.tap(find.text('701'));

    final start = find.widgetWithText(ElevatedButton, 'Lancer le Match');
    await tester.tap(start);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bull (50)'));
    await tester.pumpAndSettle();
    expect(_cardText(_playerCard('Camille'), '651'), findsOneWidget);

    Future<void> returnToSetup() async {
      await tester.tap(find.widgetWithText(OutlinedButton, 'Configuration'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Quitter le match'));
      await tester.pumpAndSettle();
    }

    await returnToSetup();
    final camille = find.widgetWithText(ListTile, 'Camille');
    final alex = find.widgetWithText(ListTile, 'Alex');
    expect(camille, findsOneWidget);
    expect(alex, findsOneWidget);
    expect(tester.getCenter(camille).dy, lessThan(tester.getCenter(alex).dy));
    expect(
      find.ancestor(
        of: find.text('701'),
        matching: find.byWidgetPredicate(
          (widget) => widget is Semantics && widget.properties.selected == true,
        ),
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('301'));
    await tester.tap(start);
    await tester.pumpAndSettle();
    expect(_cardText(_playerCard('Camille'), '301'), findsOneWidget);
    expect(_cardText(_playerCard('Alex'), '301'), findsOneWidget);

    await returnToSetup();
    await tester.tap(find.text('Tout vider'));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNothing);
    expect(tester.widget<ElevatedButton>(start).onPressed, isNull);
  });

  testWidgets('Le jeu libre cumule les points sans plafond', (
    WidgetTester tester,
  ) async {
    final controller = await _startMatch(
      tester,
      playerCount: 1,
      freePlay: true,
    );
    final card = _playerCard('Joueur 1');
    expect(find.text('Jeu libre'), findsOneWidget);
    expect(_cardText(card, '0'), findsOneWidget);

    await tester.tap(find.text('Bull (50)'));
    await tester.pumpAndSettle();
    expect(_cardText(card, '50'), findsNWidgets(2));
    expect(_cardText(card, 'Bullseye'), findsNothing);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Tir manqué'));
    await tester.pumpAndSettle();
    expect(_cardText(card, 'x'), findsOneWidget);
    expect(_cardText(card, '50'), findsNWidgets(2));

    const triple20 = DartThrow(
      sector: 20,
      multiplier: Multiplier.triple,
      x: 0,
      y: 102,
    );
    for (var count = 0; count < 11; count++) {
      controller.processThrow(triple20);
    }
    await tester.pumpAndSettle();
    expect(_cardText(card, '710'), findsOneWidget);
    expect(find.textContaining('REMPORTE LE MATCH'), findsNothing);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Annuler'));
    await tester.pumpAndSettle();
    expect(_cardText(card, '650'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Recommencer'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Recommencer'));
    await tester.pumpAndSettle();
    expect(_cardText(card, '0'), findsOneWidget);
    expect(find.text('Jeu libre'), findsOneWidget);

    controller.processThrow(
      const DartThrow(sector: 1, multiplier: Multiplier.single, x: 30, y: 80),
    );
    await tester.pumpAndSettle();
    expect(_cardText(card, '1'), findsNWidgets(2));
  });

  testWidgets('L’interface et ses modales suivent le thème du téléphone', (
    WidgetTester tester,
  ) async {
    final platform = tester.platformDispatcher;
    platform.platformBrightnessTestValue = Brightness.light;
    addTearDown(platform.clearPlatformBrightnessTestValue);
    await tester.binding.setSurfaceSize(const Size(_screenWidth, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: DartboardApp()));

    final setupTitle = find.text('Configuration de la Partie');
    expect(Theme.of(tester.element(setupTitle)).brightness, Brightness.light);
    await _addNamedPlayer(tester, 'Joueur 1');
    await tester.tap(find.text('Lancer le Match'));
    await tester.pumpAndSettle();

    for (final brightness in [Brightness.light, Brightness.dark]) {
      platform.platformBrightnessTestValue = brightness;
      await tester.pumpAndSettle();
      final theme = Theme.of(tester.element(find.byType(GameScreen)));
      final colors = theme.colorScheme;
      expect(theme.brightness, brightness);
      expect(colors.primaryContainer, dartboardYellow);
      expect(
        _contrast(colors.onPrimaryContainer, dartboardYellow),
        greaterThan(7),
      );
      expect(_contrast(colors.onSurface, colors.surface), greaterThan(7));
      expect(
        _contrast(colors.onSurfaceVariant, colors.surface),
        greaterThan(7),
      );

      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Drawer>(find.byType(Drawer)).backgroundColor,
        theme.scaffoldBackgroundColor,
      );
      await tester.tap(find.byTooltip('Fermer le menu'));
      await tester.pumpAndSettle();

      for (final (action, confirmation) in [
        ('Recommencer', 'Recommencer'),
        ('Configuration', 'Quitter le match'),
      ]) {
        await tester.tap(find.widgetWithText(OutlinedButton, action));
        await tester.pumpAndSettle();
        final confirm = find.widgetWithText(ElevatedButton, confirmation);
        final style = tester.widget<ElevatedButton>(confirm).style!;
        final background = style.backgroundColor!.resolve({})!;
        expect(background.computeLuminance(), lessThan(0.15));
        expect(
          _contrast(style.foregroundColor!.resolve({})!, background),
          greaterThan(7),
        );
        expect(
          Theme.of(tester.element(confirm)).dialogTheme.backgroundColor,
          colors.surface,
        );
        await tester.tap(find.widgetWithText(TextButton, 'Annuler'));
        await tester.pumpAndSettle();
      }
    }
  });

  testWidgets('Un nom vide ne peut pas être ajouté à la partie', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(_screenWidth, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: DartboardApp()));

    final start = find.widgetWithText(ElevatedButton, 'Lancer le Match');
    final add = find.widgetWithText(OutlinedButton, 'Ajouter');
    expect(tester.widget<ElevatedButton>(start).onPressed, isNull);

    final nameField = find.byType(TextField);
    for (final blank in ['', '   ']) {
      await tester.enterText(nameField, blank);
      await tester.pumpAndSettle();
      expect(tester.widget<OutlinedButton>(add).onPressed, isNull);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.byType(ListTile), findsNothing);
      expect(tester.widget<ElevatedButton>(start).onPressed, isNull);
    }

    await tester.enterText(nameField, '  Camille  ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, 'Camille'), findsOneWidget);
    expect(tester.widget<OutlinedButton>(add).onPressed, isNull);
    expect(tester.widget<ElevatedButton>(start).onPressed, isNotNull);

    await tester.tap(find.byTooltip('Supprimer Camille'));
    await tester.pumpAndSettle();
    expect(tester.widget<ElevatedButton>(start).onPressed, isNull);

    await _addNamedPlayer(tester, 'Alex');
    await tester.tap(find.text('301'));
    await tester.pumpAndSettle();
    await tester.tap(start);
    await tester.pumpAndSettle();
    expect(_playerCard('Alex'), findsOneWidget);
    expect(_cardText(_playerCard('Alex'), '301'), findsOneWidget);
  });

  testWidgets(
    'Les actions de partie occupent deux lignes au-dessus de la barre Android',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(_screenWidth, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const navigationBarHeight = 48.0;
      tester.view.padding = FakeViewPadding(
        bottom: navigationBarHeight * tester.view.devicePixelRatio,
      );
      tester.view.viewPadding = tester.view.padding;
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);

      await tester.pumpWidget(const ProviderScope(child: DartboardApp()));
      expect(find.text('Configuration de la Partie'), findsOneWidget);

      await _addNamedPlayer(tester, 'Joueur 1');
      await tester.tap(find.text('Lancer le Match'));
      await tester.pumpAndSettle();

      final appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.actions, hasLength(1));
      expect(find.byIcon(Icons.menu), findsOneWidget);

      final firstButton = find.widgetWithText(ElevatedButton, 'Bull (50)');
      final lastButton = find.widgetWithText(ElevatedButton, 'S20 (20)');
      final simulatorScroll = find.ancestor(
        of: firstButton,
        matching: find.byType(Scrollable),
      );
      expect(find.text('Simulateur'), findsNothing);
      expect(tester.getTopLeft(firstButton).dx, 16);
      expect(tester.getCenter(firstButton).dy, tester.getCenter(lastButton).dy);
      expect(lastButton.hitTestable(), findsNothing);

      await tester.drag(simulatorScroll, const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(lastButton.hitTestable(), findsOneWidget);

      final undo = find.widgetWithText(OutlinedButton, 'Annuler');
      final miss = find.widgetWithText(OutlinedButton, 'Tir manqué');
      final replay = find.widgetWithText(OutlinedButton, 'Recommencer');
      final setup = find.widgetWithText(OutlinedButton, 'Configuration');
      expect(tester.getCenter(undo).dy, tester.getCenter(miss).dy);
      expect(tester.getCenter(replay).dy, tester.getCenter(setup).dy);
      expect(tester.getCenter(undo).dx, tester.getCenter(replay).dx);
      expect(tester.getCenter(miss).dx, tester.getCenter(setup).dx);
      expect(tester.getCenter(miss).dx, greaterThan(tester.getCenter(undo).dx));
      expect(
        tester.getCenter(replay).dy,
        greaterThan(tester.getCenter(undo).dy),
      );
      expect(
        tester.getRect(undo).top,
        greaterThanOrEqualTo(tester.getRect(simulatorScroll).bottom),
      );
      expect(
        tester.getRect(setup).bottom,
        lessThanOrEqualTo(900 - navigationBarHeight),
      );

      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();

      expect(find.text('Menu & Paramètres'), findsOneWidget);
      await tester.tap(
        find.widgetWithText(SwitchListTile, 'Afficher le simulateur'),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(Drawer),
          matching: find.byIcon(Icons.close),
        ),
      );
      await tester.pumpAndSettle();

      expect(firstButton, findsNothing);
      expect(undo.hitTestable(), findsOneWidget);
      expect(miss.hitTestable(), findsOneWidget);

      await tester.tap(replay);
      await tester.pumpAndSettle();
      expect(find.text('Recommencer la manche ?'), findsOneWidget);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Recommencer'));
      await tester.pumpAndSettle();

      await tester.tap(setup);
      await tester.pumpAndSettle();
      expect(find.text('Retour à la configuration ?'), findsOneWidget);
      await tester.tap(find.text('Quitter le match'));
      await tester.pumpAndSettle();
      expect(find.text('Configuration de la Partie'), findsOneWidget);
    },
  );

  testWidgets('Deux joueurs gardent les résultats de leur dernier tour', (
    WidgetTester tester,
  ) async {
    final controller = await _startMatch(tester, playerCount: 2);
    final firstCard = _playerCard('Joueur 1');
    final secondCard = _playerCard('Joueur 2');

    expect(tester.getSize(firstCard).width, _fullCardWidth);
    expect(tester.getSize(secondCard).width, _fullCardWidth);
    expect(tester.getTopLeft(firstCard).dx, _cardSideMargin);
    expect(tester.getTopRight(firstCard).dx, _screenWidth - _cardSideMargin);
    expect(
      tester.getTopLeft(secondCard).dy,
      greaterThan(tester.getBottomLeft(firstCard).dy),
    );

    await tester.tap(find.text('Bull (50)'));
    await tester.pumpAndSettle();
    controller.processThrow(
      const DartThrow(sector: 0, multiplier: Multiplier.single, x: 0, y: 175),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(OutlinedButton, 'Tir manqué'));
    await tester.pumpAndSettle();

    expect(_cardText(firstCard, '451'), findsOneWidget);
    expect(_cardText(firstCard, '50'), findsOneWidget);
    expect(_cardText(firstCard, 'x'), findsNWidgets(2));
    expect(_cardText(secondCard, 'x'), findsNothing);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Annuler'));
    await tester.pump(const Duration(milliseconds: 1500));
    expect(_cardText(firstCard, 'x'), findsOneWidget);

    for (var index = 0; index < 4; index++) {
      controller.registerMiss();
    }
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();
    expect(_cardText(firstCard, 'x'), findsNothing);
    expect(_cardText(secondCard, 'x'), findsNWidgets(3));
  });

  testWidgets(
    'La troisième case reste visible avant le changement de carte principale',
    (WidgetTester tester) async {
      final controller = await _startMatch(tester, playerCount: 5);
      final firstCard = _playerCard('Joueur 1');
      final secondCard = _playerCard('Joueur 2');
      final thirdCard = _playerCard('Joueur 3');
      final fourthCard = _playerCard('Joueur 4');
      final fifthCard = _playerCard('Joueur 5');

      expect(tester.getSize(firstCard).width, _fullCardWidth);
      expect(tester.getSize(secondCard).width, lessThan(_fullCardWidth / 3));
      expect(tester.getTopLeft(secondCard).dx, _cardSideMargin);
      expect(tester.getTopLeft(secondCard).dy, tester.getTopLeft(thirdCard).dy);
      expect(tester.getTopLeft(thirdCard).dy, tester.getTopLeft(fourthCard).dy);
      expect(
        tester.getTopLeft(fifthCard).dy,
        greaterThan(tester.getTopLeft(fourthCard).dy),
      );

      controller.registerMiss();
      controller.registerMiss();
      controller.processThrow(
        const DartThrow(
          sector: 20,
          multiplier: Multiplier.double,
          x: 0,
          y: 166,
        ),
      );
      await tester.pump();
      expect(tester.getSize(firstCard).width, _fullCardWidth);
      expect(_cardText(firstCard, 'x'), findsNWidgets(2));
      expect(_cardText(firstCard, '40'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1400));
      expect(_cardText(firstCard, '40'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(tester.getSize(secondCard).width, _fullCardWidth);
      expect(tester.getSize(firstCard).width, lessThan(_fullCardWidth / 3));
      expect(find.text('40'), findsNothing);
      expect(find.text('x'), findsNothing);
    },
  );

  testWidgets(
    'La cible garde les impacts du tour jusqu’au changement de joueur',
    (WidgetTester tester) async {
      final controller = await _startMatch(tester, playerCount: 2);
      const bull = DartThrow(
        sector: 25,
        multiplier: Multiplier.double,
        x: 0,
        y: 0,
      );
      const single = DartThrow(
        sector: 20,
        multiplier: Multiplier.single,
        x: 0,
        y: 80,
      );

      controller.processThrow(bull);
      controller.processThrow(bull);
      controller.processThrow(single);
      await tester.pump();
      expect(_impactRadii(tester), [8, 14, 8]);

      controller.undoLastThrow();
      await tester.pump();
      expect(_impactRadii(tester), [8, 14]);

      controller.registerMiss();
      await tester.pump();
      expect(_impactRadii(tester), [8, 14]);

      await tester.pump(const Duration(milliseconds: 1500));
      expect(_impactRadii(tester), isEmpty);
    },
  );
}

double _contrast(Color a, Color b) {
  final first = a.computeLuminance() + 0.05;
  final second = b.computeLuminance() + 0.05;
  return first > second ? first / second : second / first;
}

List<double> _impactRadii(WidgetTester tester) {
  final boardPaint = find.descendant(
    of: find.byType(DartboardWidget),
    matching: find.byType(CustomPaint),
  );
  final canvas = TestRecordingCanvas();
  tester
      .widget<CustomPaint>(boardPaint)
      .painter!
      .paint(canvas, tester.getSize(boardPaint));

  return [
    for (final record in canvas.invocations)
      if (record.invocation.memberName == #drawCircle &&
          (record.invocation.positionalArguments[2] as Paint).color
                  .toARGB32() ==
              dartboardImpact.toARGB32())
        record.invocation.positionalArguments[1] as double,
  ];
}

Future<GameController> _startMatch(
  WidgetTester tester, {
  required int playerCount,
  bool freePlay = false,
}) async {
  await tester.binding.setSurfaceSize(const Size(_screenWidth, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(const ProviderScope(child: DartboardApp()));
  for (var index = 0; index < playerCount; index++) {
    await _addNamedPlayer(tester, 'Joueur ${index + 1}');
  }
  if (freePlay) await tester.tap(find.text('Jeu libre'));
  await tester.tap(find.text('Lancer le Match'));
  await tester.pumpAndSettle();

  final container = ProviderScope.containerOf(
    tester.element(find.byType(GameScreen)),
  );
  return container.read(gameControllerProvider.notifier);
}

Future<void> _addNamedPlayer(WidgetTester tester, String name) async {
  await tester.enterText(find.byType(TextField), name);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Ajouter'));
  await tester.pumpAndSettle();
}

Finder _playerCard(String name) {
  final playerName = find.descendant(
    of: find.byType(PlayerScoreboard),
    matching: find.text(name),
  );
  return find.ancestor(
    of: playerName,
    matching: find.byType(AnimatedContainer),
  );
}

Finder _cardText(Finder card, String text) =>
    find.descendant(of: card, matching: find.text(text));
