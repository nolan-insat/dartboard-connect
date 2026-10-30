class DartThrow {
  final int sector;     // 1 à 20, ou 25 (Outer Bull), 50 (Bullseye), 0 (Hors cible)
  final int multiplier; // 1 (Simple), 2 (Double), 3 (Triple), ou 0

  DartThrow({required this.sector, required this.multiplier});

  // Propriété calculée (getter) qui retourne le score total du tir
  int get score => sector * multiplier;

  // Formatage pour l'affichage dans l'interface (ex: "T20", "D16", "Bullseye")
  @override
  String toString() {
    if (sector == 0) return "Miss";
    if (sector == 25) return "Outer Bull";
    if (sector == 50) return "Bullseye";
    if (multiplier == 1) return "S$sector";
    if (multiplier == 2) return "D$sector";
    if (multiplier == 3) return "T$sector";
    return "$multiplier x $sector";
  }
}