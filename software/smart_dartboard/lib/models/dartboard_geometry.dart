import 'dart:math' as math;
import 'dart_throw.dart';

class DartboardGeometry {
  // Rayons réglementaires en millimètres
  static const double radiusInnerBull = 6.35;
  static const double radiusOuterBull = 15.9;
  static const double radiusTripleInner = 97.0;
  static const double radiusTripleOuter = 107.0;
  static const double radiusDoubleInner = 162.0;
  static const double radiusDoubleOuter = 170.0;

  // Ordre des secteurs en tournant dans le sens horaire à partir du 20 (en haut)
  static const List<int> sectors = [
    20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5
  ];

  /// Convertit des coordonnées cartésiennes (x, y) en DartThrow
  static DartThrow calculateThrow(double x, double y) {
    final double radius = math.sqrt(x * x + y * y);

    // 1. En dehors de la cible
    if (radius > radiusDoubleOuter) {
      return DartThrow(
        sector: 0,
        multiplier: Multiplier.single,
        x: x,
        y: y,
      );
    }

    // 2. Double Bull (50 pts)
    if (radius <= radiusInnerBull) {
      return DartThrow(
        sector: 25,
        multiplier: Multiplier.double,
        x: x,
        y: y,
      );
    }

    // 3. Simple Bull (25 pts)
    if (radius <= radiusOuterBull) {
      return DartThrow(
        sector: 25,
        multiplier: Multiplier.single,
        x: x,
        y: y,
      );
    }

    // 4. Calcul de l'angle pour trouver le secteur (0 à 359°)
    // atan2(y, x) donne 0 à droite (est), nous voulons 0 en haut (nord = 20)
    double angle = math.atan2(y, x) * (180 / math.pi);
    // Rotation pour aligner le 20 à 90° trigonométrique vers le haut
    double normalizedAngle = (90 - angle) % 360;
    if (normalizedAngle < 0) normalizedAngle += 360;

    // Décalage d'un demi-secteur (9°) car le 20 s'étend de -9° à +9°
    final double sectorAngle = (normalizedAngle + 9) % 360;
    final int sectorIndex = (sectorAngle / 18).floor() % 20;
    final int sectorValue = sectors[sectorIndex];

    // 5. Détermination du multiplicateur selon le rayon
    Multiplier multiplier = Multiplier.single;
    if (radius >= radiusTripleInner && radius <= radiusTripleOuter) {
      multiplier = Multiplier.triple;
    } else if (radius >= radiusDoubleInner && radius <= radiusDoubleOuter) {
      multiplier = Multiplier.double;
    }

    return DartThrow(
      sector: sectorValue,
      multiplier: multiplier,
      x: x,
      y: y,
    );
  }
}