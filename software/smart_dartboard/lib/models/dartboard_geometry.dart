import 'dart:math' as math;
import 'dart_throw.dart';

class DartboardGeometry {
  // Rayons des zones (en millimètres par rapport au centre 0,0)
  // À AJUSTER SELON LES DIMENSIONS RÉELLES DE TA CIBLE STM32
  static const double radiusInnerBull = 6.35;
  static const double radiusOuterBull = 15.9;
  static const double radiusTripleInner = 99.0;
  static const double radiusTripleOuter = 107.0;
  static const double radiusDoubleInner = 162.0;
  static const double radiusDoubleOuter = 170.0;

  // Ordre des secteurs sur la cible. 
  // On commence à l'axe X positif (3 heures, la droite) et on tourne dans le sens anti-horaire.
  // 3h = secteur 6, puis 13, puis 4, etc. Le secteur 20 est à 90° (midi).
  static const List<int> sectors = [
    6, 13, 4, 18, 1, 20, 5, 12, 9, 14, 11, 8, 16, 7, 19, 3, 17, 2, 15, 10
  ];

  static DartThrow calculateThrow(double x, double y) {
    // 1. Calcul de la distance par rapport au centre (Théorème de Pythagore)
    final double radius = math.sqrt(x * x + y * y);

    // 2. Détermination de la zone touchée (Multiplicateur)
    if (radius > radiusDoubleOuter) {
      return DartThrow(sector: 0, multiplier: 0); // Hors cible (Miss)
    }
    if (radius <= radiusInnerBull) {
      return DartThrow(sector: 50, multiplier: 1); // Bullseye rouge (compte souvent comme double 25 selon les jeux, mais 50 est standard)
    }
    if (radius <= radiusOuterBull) {
      return DartThrow(sector: 25, multiplier: 1); // Bullseye vert
    }

    int multiplier = 1; // Simple par défaut
    if (radius >= radiusTripleInner && radius <= radiusTripleOuter) {
      multiplier = 3;
    } else if (radius >= radiusDoubleInner && radius <= radiusDoubleOuter) {
      multiplier = 2;
    }

    // 3. Calcul de l'angle (en degrés)
    // atan2 renvoie l'angle en radians de -π à +π. On convertit en degrés.
    double angleDegrees = math.atan2(y, x) * 180 / math.pi;
    
    // Normalisation de l'angle pour l'avoir entre 0° et 360°
    if (angleDegrees < 0) {
      angleDegrees += 360;
    }

    // 4. Détermination du secteur (1 à 20)
    // La cible a 20 secteurs, donc chaque secteur fait 18° (360 / 20).
    // On décale de +9° car le secteur 6 (à l'axe X, 0°) s'étend de -9° à +9°.
    int sectorIndex = ((angleDegrees + 9) % 360) ~/ 18;
    int sector = sectors[sectorIndex];

    return DartThrow(sector: sector, multiplier: multiplier);
  }
}