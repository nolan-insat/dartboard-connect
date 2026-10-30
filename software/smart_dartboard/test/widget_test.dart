import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_dartboard/main.dart';

void main() {
  testWidgets('Test de chargement de DartboardApp', (WidgetTester tester) async {
    // On charge l'application enveloppée dans un ProviderScope pour Riverpod
    await tester.pumpWidget(
      const ProviderScope(
        child: DartboardApp(),
      ),
    );

    // Vérifie que le titre de la barre d'application est bien présent à l'écran
    expect(find.text('Cible Connectée - Mode 501'), findsOneWidget);
  });
}