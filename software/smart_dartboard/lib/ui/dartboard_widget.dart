import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/dartboard_geometry.dart';

class DartboardWidget extends StatelessWidget {
  final double? lastHitX;
  final double? lastHitY;
  final double size;

  const DartboardWidget({
    super.key,
    this.lastHitX,
    this.lastHitY,
    this.size = 280,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DartboardPainter(lastHitX: lastHitX, lastHitY: lastHitY),
      ),
    );
  }
}

class _DartboardPainter extends CustomPainter {
  final double? lastHitX;
  final double? lastHitY;

  _DartboardPainter({this.lastHitX, this.lastHitY});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    // Facteur d'échelle pour faire correspondre le rayon max (170 mm) au widget
    final scale = (size.width / 2) / (DartboardGeometry.radiusDoubleOuter + 10);

    final paintFill = Paint()..style = PaintingStyle.fill;
    final paintStroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = Colors.black
      ..strokeWidth = 1.0;

    // 1. Fond noir extérieur
    paintFill.color = Colors.black;
    canvas.drawCircle(center, (DartboardGeometry.radiusDoubleOuter + 10) * scale, paintFill);

    // 2. Tracé des 20 secteurs (du bord extérieur vers le centre)
    const angleStep = 2 * math.pi / 20;
    // Décalage pour aligner le secteur 20 à midi (90° / -pi/2)
    const startAngleOffset = -math.pi / 2 - (angleStep / 2);

    for (int i = 0; i < 20; i++) {
      final double startAngle = startAngleOffset + (i * angleStep);
      final bool isEven = i % 2 == 0;

      // Anneau Simple Extérieur
      paintFill.color = isEven ? Colors.black : const Color(0xFFF3E5AB);
      _drawSegment(canvas, center, DartboardGeometry.radiusDoubleInner * scale,
          DartboardGeometry.radiusDoubleOuter * scale, startAngle, angleStep, paintFill);

      // Anneau Double
      paintFill.color = isEven ? const Color(0xFFE53935) : const Color(0xFF43A047);
      _drawSegment(canvas, center, DartboardGeometry.radiusDoubleInner * scale,
          DartboardGeometry.radiusDoubleOuter * scale, startAngle, angleStep, paintFill);

      // Anneau Simple Intérieur
      paintFill.color = isEven ? Colors.black : const Color(0xFFF3E5AB);
      _drawSegment(canvas, center, DartboardGeometry.radiusTripleOuter * scale,
          DartboardGeometry.radiusDoubleInner * scale, startAngle, angleStep, paintFill);

      // Anneau Triple
      paintFill.color = isEven ? const Color(0xFFE53935) : const Color(0xFF43A047);
      _drawSegment(canvas, center, DartboardGeometry.radiusTripleInner * scale,
          DartboardGeometry.radiusTripleOuter * scale, startAngle, angleStep, paintFill);

      // Simple vers le centre
      paintFill.color = isEven ? Colors.black : const Color(0xFFF3E5AB);
      _drawSegment(canvas, center, DartboardGeometry.radiusOuterBull * scale,
          DartboardGeometry.radiusTripleInner * scale, startAngle, angleStep, paintFill);
    }

    // 3. Bullseye extérieur (vert / 25 pts)
    paintFill.color = const Color(0xFF43A047);
    canvas.drawCircle(center, DartboardGeometry.radiusOuterBull * scale, paintFill);
    canvas.drawCircle(center, DartboardGeometry.radiusOuterBull * scale, paintStroke);

    // 4. Bullseye intérieur (rouge / 50 pts)
    paintFill.color = const Color(0xFFE53935);
    canvas.drawCircle(center, DartboardGeometry.radiusInnerBull * scale, paintFill);
    canvas.drawCircle(center, DartboardGeometry.radiusInnerBull * scale, paintStroke);

    // 5. Marqueur du point d'impact
    if (lastHitX != null && lastHitY != null) {
      // Conversion des coordonnées cartésiennes vers l'espace canvas (Y inversé)
      final hitOffset = Offset(
        center.dx + (lastHitX! * scale),
        center.dy - (lastHitY! * scale),
      );

      final markerPaint = Paint()
        ..color = Colors.cyanAccent
        ..style = PaintingStyle.fill;
      final borderMarker = Paint()
        ..color = Colors.black
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;

      canvas.drawCircle(hitOffset, 6.0, markerPaint);
      canvas.drawCircle(hitOffset, 6.0, borderMarker);
    }
  }

  void _drawSegment(Canvas canvas, Offset center, double innerR, double outerR,
      double startAngle, double sweepAngle, Paint paint) {
    final path = Path();
    path.arcTo(Rect.fromCircle(center: center, radius: outerR), startAngle, sweepAngle, false);
    path.arcTo(Rect.fromCircle(center: center, radius: innerR), startAngle + sweepAngle, -sweepAngle, false);
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _DartboardPainter oldDelegate) {
    return oldDelegate.lastHitX != lastHitX || oldDelegate.lastHitY != lastHitY;
  }
}