Ce répertoire contiendra le code PC (traitement et IHM).
# Moteur de Jeu & Architecture État (`GameController`)

### Rôle du module
Le fichier `lib/controllers/game_controller.dart` implémente la **couche métier (Business Logic Layer)** de l'application Smart Dartboard. Il est totalement découplé de l'interface graphique (UI Flutter) et de la couche matérielle (communication série USB avec le STM32). Il reçoit un objet géométrique abstrait (`DartThrow`) et applique les règles officielles de la fédération de fléchettes (modes 301 / 501 / 701 en *Double-Out*).

### Architecture & Choix Technologiques
* **State Management : Riverpod 3 (`NotifierProvider`)**
  * Centralisation de l'état de la partie dans un objet unique `GameState` (liste des joueurs, index du joueur actif, mode de score, statut de fin de match).
  * Flux de données unidirectionnel (UDF) : `Capteur STM32 / UI -> GameController (Action) -> Nouveau GameState -> Re-rendu automatique des Widgets`.
* **Design Pattern Memento (Système d'annulation / Undo)**
  * Avant chaque impact traité, un clonage profond (`state.clone()`) est empilé dans un historique privé `List<GameState> _history`.
  * Permet d'annuler à tout moment une fausse détection matérielle (rebond ou vibration parasite des capteurs piézoélectriques) en restaurant exactement l'état antérieur (score, volée, joueur actif) en complexité $O(1)$.
* **Rotation dynamique multi-joueurs**
  * Gestion de $N$ joueurs ($N \ge 1$) via indexation circulaire modulaire : `nextIndex = (currentIndex + 1) % players.length`.

### Algorithme de traitement d'un impact (`processThrow`)

| Condition sur `remainingScore` (`score - points`) | Règle métier appliquée | Transition d'état |
| :--- | :--- | :--- |
| `< 0` ou `== 1` | **BUST** (Dépassement ou blocage sur 1) | Score restauré à `turnStartScore`, volée réinitialisée, joueur suivant. |
| `== 0` et `hit.isDouble == false` | **BUST** (Sortie sans Double) | Score restauré à `turnStartScore`, volée réinitialisée, joueur suivant. |
| `== 0` et `hit.isDouble == true` | **VICTOIRE** (*Game Shot*) | Score mis à `0`, `isGameOver = true`, verrouillage des tirs. |
| `> 1` | **Tir valide** | Décrémentation du score, `throwsThisTurn++`. Au 3e tir : validation de `turnStartScore` et passage au joueur suivant. |


# Modélisation des Données d'Impact (`DartThrow` & `Multiplier`)

### Rôle du module
Le fichier `lib/models/dart_throw.dart` définit le modèle de données immuable (**Value Object**) représentant l'impact d'une fléchette. Il constitue l'interface de données standardisée entre le module de calcul géométrique (`DartboardGeometry`), le moteur de règles (`GameController`) et le rendu graphique (`DartboardWidget`).

### Conception & Principes Génie Logiciel
* **Immuabilité stricte (`final` & `const`)** : Un impact physique étant un événement passé invariable, tous ses attributs sont verrouillés à l'instanciation. Cela garantit l'intégrité de la pile d'historique (*Undo*) sans risque d'effet de bord par référence partagée.
* **Typage fort par énumération (`enum Multiplier`)** : Remplacement des constantes entières arbitraires ("Magic Numbers" 1, 2, 3) par un type énuméré strict (`single`, `double`, `triple`), éliminant à la compilation toute valeur de multiplicateur invalide.
* **Absence de redondance (*Computed Properties*)** : Le score (`points`) et la validité de sortie (`isDouble`) ne sont pas stockés en mémoire mais dérivés dynamiquement par des *getters*, garantissant une source unique de vérité (*Single Source of Truth*).

### Modélisation unifiée des cas particuliers
La structure unifie tous les cas réglementaires d'une cible officielle sans embranchement conditionnel complexe :

| Zone touchée sur la cible | `sector` | `multiplier` | `points` (calculé) | `isDouble` (calculé) |
| :--- | :---: | :---: | :---: | :---: |
| **Hors cible (Miss / Pneu)** | `0` | `Multiplier.single` | `0` | `false` |
| **Secteur standard (ex: Triple 20)** | `20` | `Multiplier.triple` | `60` | `false` |
| **Anneau extérieur (ex: Double 16)** | `16` | `Multiplier.double` | `32` | `true` |
| **Outer Bull (Anneau vert central)** | `25` | `Multiplier.single` | `25` | `false` |
| **Inner Bull / Bullseye (Centre rouge)** | `25` | `Multiplier.double` | `50` | `true` |

> **Astuce d'architecture :** Modéliser le *Bullseye* central comme un `sector: 25` associé à `Multiplier.double` permet de valider nativement la règle officielle de sortie sur le Bullseye en mode *501 Double-Out* via le getter `isDouble`, sans aucun cas particulier dans le `GameController`.


# Moteur Géométrique & Conversion Polaire (`DartboardGeometry`)

### Rôle du module
Le fichier `lib/models/dartboard_geometry.dart` assure la traduction mathématique entre l'espace continu des capteurs matériels — coordonnées cartésiennes $(x, y)$ en millimètres centrées sur le *Bullseye* — et l'espace discret réglementaire d'une cible de fléchettes (`sector`, `multiplier`). Implémenté sous forme de fonction pure statique (`calculateThrow`), il garantit une complexité temporelle constante $O(1)$ à chaque impact.

### Spécifications Dimensionnelles (Norme Officielle WDF)
L'origine $(0,0)$ est fixée au centre exact de la cible ($X$ positif vers la droite / secteur 6, $Y$ positif vers le haut / secteur 20) :

| Zone Radiale | Intervalle du rayon $r$ (en mm) | Attribution Métier |
| :--- | :---: | :--- |
| **Inner Bull (Bullseye)** | $0 \le r \le 6,35$ | Secteur `25` • `Multiplier.double` (50 pts) |
| **Outer Bull** | $6,35 < r \le 15,9$ | Secteur `25` • `Multiplier.single` (25 pts) |
| **Anneau Triple** | $97,0 \le r \le 107,0$ | Secteur angulaire • `Multiplier.triple` |
| **Anneau Double** | $162,0 \le r \le 170,0$ | Secteur angulaire • `Multiplier.double` |
| **Zones Simples** | $15,9 < r < 97,0$ ou $107,0 < r < 162,0$ | Secteur angulaire • `Multiplier.single` |
| **Hors Cible (Miss)** | $r > 170,0$ | Secteur `0` • `Multiplier.single` (0 pt) |

### Algorithme de Changement de Repère $(x, y) \rightarrow (r, \theta)$
1. **Calcul radial et filtrage rapide (*Early Exit*)** :
   $$r = \sqrt{x^2 + y^2}$$
   Si $r > 170\text{ mm}$ ou $r \le 15,9\text{ mm}$, la zone est circulaire et isotrope : le calcul trigonométrique est court-circuité.
2. **Calcul de l'angle trigonométrique** :
   $$\alpha = \operatorname{atan2}(y, x) \times \frac{180}{\pi} \in ]-180^\circ, 180^\circ]$$
3. **Réalignement sur le référentiel horaire de la cible (Nord = $0^\circ$)** :
   $$\theta_{\text{norm}} = (90^\circ - \alpha) \bmod 360^\circ$$
4. **Compensation du centrage des secteurs ($\Delta = +9^\circ$) et discrétisation** :
   Chaque secteur couvrant $\frac{360^\circ}{20} = 18^\circ$ et le secteur `20` étant centré sur $0^\circ$ ($[-9^\circ, +9^\circ]$), un déphasage d'un demi-secteur permet une division entière directe vers une *Lookup Table* (`sectors`) :
   $$\text{index} = \left\lfloor \frac{(\theta_{\text{norm}} + 9^\circ) \bmod 360^\circ}{18^\circ} \right\rfloor \in \{0, \dots, 19\}$$

---

# Modèle d'État de la Partie (`GameState`)


### Rôle du module
Le fichier `lib/models/game_state.dart` définit la structure de données représentant l'état complet d'un match en cours. Il est utilisé comme état exposé (`state`) par le contrôleur Riverpod (`GameController`) afin de piloter l'affichage des scores, du joueur actif, du mode de jeu et de l'état de fin de partie.

### Structure de l'état
- `players` (`List<Player>`) : liste des joueurs participants dans l'ordre de passage.
- `currentPlayerIndex` (`int`) : index du joueur actif dans `players`.
- `startingScore` (`int`) : score de départ de la manche (ex. `301`, `501`, `701`).
- `isGameOver` (`bool`, défaut `false`) : passe à `true` lorsqu'un joueur atteint `0` selon les règles de fin de partie.

### Stratégies de duplication : `copyWith` vs `clone`

- **`copyWith(...)`** : construit une nouvelle instance de `GameState` en ne remplaçant que les champs passés en argument (via l'opérateur `??`), facilitant les transitions d'état propres (changement de joueur actif, passage à `isGameOver: true`, etc.).
- **`clone()`** : réalise un clonage profond de la liste des joueurs en appelant `p.clone()` sur chaque élément, produisant un instantané isolé des mutations ultérieures. Ce mécanisme permet au contrôleur de stocker des états antérieurs fiables pour l'annulation de coups (`Undo`).


# Modèle Joueur (`Player`)

### Rôle du module
Le fichier `lib/models/player.dart` représente l'état individuel d'un joueur au sein d'une partie (`GameState`). Il combine l'identité du participant avec les informations nécessaires au suivi d'une volée de trois fléchettes et à l'application de la règle du *Bust*.

### Attributs & Rôle Métier
- `id` (`final String`) : identifiant unique du joueur.
- `name` (`final String`) : nom affiché sur la carte joueur et lors de la victoire.
- `score` (`int`) : score restant à ramener à `0` en mode *Double-Out*.
- `turnStartScore` (`int`) : score du joueur au début de sa volée en cours (initialisé par défaut à `score` via la liste d'initialisation du constructeur). Permet de restaurer le score en cas de *Bust*.
- `throwsThisTurn` (`int`, défaut `0`) : nombre de fléchettes déjà lancées durant le tour courant (de `0` à `2` avant rotation).

### Duplication d'état (`clone()`)
- La méthode `clone()` retourne une nouvelle instance `Player` portant les mêmes valeurs d'attributs, permettant à `GameState.clone()` de réaliser une copie profonde de la liste des joueurs pour l'historique d'annulation (`Undo`).

# Assistant de Fin de Partie (`CheckoutAssistant`)

### Rôle du module
Le fichier `lib/services/checkout_assistant.dart` fournit un moteur de recommandation tactique temps réel pour les fins de manches en mode *Double-Out* (301 / 501 / 701). À partir du score restant du joueur actif et du nombre de fléchettes restantes dans sa volée, il retourne la séquence optimale de segments à viser (ex. `['T20', 'S20', 'D20']`).

### Choix Algorithmiques & Structures de Données
- **Approche par Table de Correspondance (*Lookup Table*)** :
  - Stockage en `static const Map<int, List<String>>` des combinaisons officielles pour tous les scores atteignables de `2` à `170`.
  - **Avantage métier** : encode les trajectoires standards de compétition (privilégiant les doubles pairs divisibles comme `D16` et `D20`) plutôt qu'une simple décomposition arithmétique brute.
  - **Performance** : accès en complexité temporelle $O(1)$ sans allocation dynamique au runtime.
- **Gestion des *Bogey Scores* via `Set<int>`** :
  - Filtrage en $O(1)$ des 7 scores inférieurs à 170 mathématiquement impossibles à fermer en 3 fléchettes (`169, 168, 166, 165, 163, 162, 159`).
- **Contrôle de faisabilité sur la volée (`throwsLeft`)** :
  - Une suggestion n'est retournée que si `suggestion.length <= throwsLeft`, évitant d'afficher un chemin en 3 fléchettes lorsqu'il n'en reste que 1 ou 2 au joueur.

# Couche d'Abstraction Matérielle (`DartboardService`)

### Rôle du module

Le fichier `lib/services/dartboard_service.dart` définit l'interface abstraite (**Hardware Abstraction Layer**) qui isole l'application Flutter des protocoles de transport physiques. Toute source d'événements de la cible doit implémenter ce contrat en exposant un flux asynchrone standardisé (`Stream<String>`).



### Principes d'Architecture Appliqués

**Inversion de Dépendances (Principe SOLID — D)** : Le reste de l'application consomme un flux abstrait de trames ASCII (`HIT:x,y`) sans connaître l'origine matérielle de la donnée.
**Découplage Hardware / Software** : Permet le développement et la validation unitaire de l'interface et du moteur de jeu en parallèle de la conception électronique STM32 grâce à une implémentation simulée (`MockDartboardService`).
**Extensibilité multi-supports** : Facilite l'ajout futur de nouveaux canaux de communication (Web Serial API pour navigateur, Bluetooth Low Energy, Wi-Fi/WebSockets) sans modifier le moteur de jeu ni l'UI.
**Paradigme Réactif (`Stream<String>`)** : Modélise nativement la réception événementielle et non-bloquante des impacts en temps réel, tout en restreignant l'accès externe à la lecture seule (encapsulation du `StreamController`).


### Implémentations du contrat

| Classe concrète | Canal utilisé | Usage principal |

| :--- | :--- | :--- |

| **`SerialDartboardService`** | Port série USB (`flutter_libserialport`, 115200 bauds) | Mode production avec la carte STM32 sur macOS / Desktop. |

| **`MockDartboardService`** | Injection mémoire directe (`simulateHit`) | Développement hors-ligne, tests automatisés et démonstration sans matériel. |

| *(Évolution prévue)* `WebSerialDartboardService` | Web Serial API (`navigator.serial`) | Déploiement web sur navigateur Chromium. |

# Simulateur Matériel (`MockDartboardService`)

### Rôle du module
Le fichier `lib/services/mock_dartboard_service.dart` est une implémentation simulée du contrat `DartboardService`. Il permet de tester, valider et démontrer l'ensemble de l'application (parsing série, géométrie polaire, règles 501 et rendu vectoriel) sans nécessiter de carte STM32 physiquement connectée.

### Mécanismes Clés
- **Flux asynchrone multi-auditeurs (`StreamController.broadcast`)** : Permet à plusieurs composants de s'abonner simultanément aux événements simulés tout en gardant le producteur (`_controller`) encapsulé.
- **Fidélité stricte au protocole UART (`simulateHit`)** : Formate les coordonnées $(x, y)$ en trame ASCII normalisée `HIT:<x>,<y>\n` (précision à 2 décimales via `toStringAsFixed(2)`), garantissant que le simulateur traverse exactement le même pipeline de décodage que le flux matériel réel.
- **Gestion propre des ressources (`dispose`)** : Ferme explicitement le `StreamController` à la fin du cycle de vie de l'écran pour prévenir toute fuite mémoire.

# Couche de Communication Matérielle UART (`SerialDartboardService`)

### Rôle du module
Le fichier `lib/services/serial_dartboard_service.dart` est l'implémentation matérielle du contrat `DartboardService`. Il gère la découverte des ports USB, l'ouverture de la liaison série avec la carte STM32 via **Dart FFI** (`flutter_libserialport`), la lecture asynchrone des octets bruts et le réassemblage des trames ASCII.

### Spécifications de la Liaison Série
- **Interface** : USB Virtual COM Port (VCP / ST-Link / FTDI).
- **Paramètres UART** : `115200` bauds, `8` bits de données, pas de parité, `1` bit de stop (**115200 8N1**).
- **Protocole applicatif** : Trames ASCII délimitées par saut de ligne (`\n`), format `HIT:<x>,<y>\n`.

### Mécanismes Clés
- **Filtrage intelligent des ports (`getAvailablePorts`)** : Écarte automatiquement les interfaces virtuelles et périphériques Bluetooth macOS (casques, AirPods, consoles debug) pour ne lister que les ports série USB exploitables.
- **Lecture asynchrone non-bloquante (`SerialPortReader`)** : Reçoit les données brutes (`Uint8List`) sans bloquer le thread principal de rendu UI.
- **Réassemblage de trames (*Stream Framing*)** : Accumulation des octets entrants dans un tampon interne (`_buffer`) et découpage par boucle `while` sur le délimiteur `\n`. Garantit l'intégrité des messages même en cas de fragmentation ou de concaténation de paquets sur le bus USB.
- **Gestion stricte du cycle de vie (`disconnect` / `dispose`)** : Fermeture ordonnée du lecteur, du port OS et libération de la mémoire native C (`_port.dispose()`) pour éviter tout verrouillage du port COM ou fuite mémoire.
