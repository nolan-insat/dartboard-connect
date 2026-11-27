enum Multiplier { single, double, triple }

class DartThrow {
  final int sector; // 0, 1-20,25, 50
  final Multiplier multiplier;
  final double x;
  final double y;

  const DartThrow({
    required this.sector,
    required this.multiplier,
    required this.x,
    required this.y,
  });

  /// Calcule les points réels marqués par ce tir
  int get points {
    switch (multiplier) {
      case Multiplier.triple:
        return sector * 3;
      case Multiplier.double:
        return sector * 2;
      case Multiplier.single:
        return sector;
    }
  }

  /// Indique si la fléchette a atterri sur un double
  bool get isDouble => multiplier == Multiplier.double;
}