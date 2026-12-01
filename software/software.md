# Smart Dartboard — IHM Flutter

Application multiplateforme (macOS, Android, iOS) développée en **Flutter** pour la cible de fléchettes connectée *Smart Dartboard*. Elle reçoit en temps réel les coordonnées d'impact calculées par le firmware STM32 (localisation acoustique TDOA à 6 capteurs piézoélectriques), affiche les impacts sur une cible réglementaire et gère le déroulement des parties.

---

## Fonctionnalités principales

* **Visualisation temps réel :** Rendu graphique de la cible aux dimensions réglementaires (rayon double : 170 mm, origine centrée au Bullseye `(0, 0)`) et affichage dynamique des impacts.
* **Moteur de jeu & scores :** Configuration des parties (`GameSetupScreen`), gestion multi-joueurs, suivi des volées (`PlayerScoreboard`) et assistant de fin de partie (`CheckoutAssistant`).
* **Communication STM32 modulaire :** Architecture découplée autour de l'interface `DartboardService` permettant de basculer sans modifier l'IHM entre :
  * **Port série USB (macOS / Desktop)** via `flutter_libserialport`.
  * **Simulateur intégré (`MockDartboardService`)** pour tester les impacts (Bull, T20, D20, S20) sans matériel branché.

---

## Architecture du projet

```text
lib/
├── main.dart                              # Point d'entrée et écran principal de jeu
├── controllers/
│   └── game_controller.dart               # Gestion de l'état de la partie (Riverpod)
├── models/
│   ├── dart_throw.dart                    # Modèle d'un lancer (coordonnées, zone, score)
│   ├── dartboard_geometry.dart            # Conversion coordonnées (x, y) en mm -> score
│   ├── game_state.dart                    # État global d'une partie
│   └── player.dart                        # Modèle joueur
├── services/
│   ├── dartboard_service.dart             # Interface abstraite du flux de données (Stream<String>)
│   ├── serial_dartboard_service.dart      # Connexion UART / USB série (Desktop)
│   ├── mock_dartboard_service.dart        # Simulateur d'impacts pour tests et démo
│   └── checkout_assistant.dart            # Calcul des combinaisons de finition (checkouts)
├── ui/
│   ├── dartboard_theme.dart               # Charte graphique et thème de l'application
│   ├── dartboard_widget.dart              # Widget de rendu de la cible et des impacts
│   ├── game_setup_screen.dart             # Écran de configuration de la partie
│   └── player_scoreboard.dart             # Tableau des scores des joueurs
└── images/
    └── logo.jpeg                          # Logo de l'application