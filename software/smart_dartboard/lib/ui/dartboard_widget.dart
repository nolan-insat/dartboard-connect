import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/dart_throw.dart';
import '../models/dartboard_geometry.dart';
import 'dartboard_theme.dart';

class DartboardWidget extends StatelessWidget {
  final List<DartThrow?> turnThrows;
  final double size;

  const DartboardWidget({
    super.key,
    this.turnThrows = const [],
    this.size = 280,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _DartboardPainter(turnThrows)),
    );
  }
}

class _DartboardPainter extends CustomPainter {
  final List<DartThrow?> turnThrows;

  _DartboardPainter(this.turnThrows);

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.shortestSide / 2;
    if (radius <= 0) return;

    final center = size.center(Offset.zero);
    const surroundRadius = 200.0;
    final scale = radius / surroundRadius;
    final fill = Paint();
    final wire = Paint()
      ..style = PaintingStyle.stroke
      ..color = const Color(0x8030251A)
      ..strokeWidth = 0.8;

    canvas.drawCircle(
      center,
      radius - radius * 0.014,
      fill..color = const Color(0xFF0B1112),
    );
    canvas.drawCircle(
      center,
      197 * scale,
      fill..color = const Color(0xFF263235),
    );
    canvas.drawCircle(
      center,
      194 * scale,
      fill..color = const Color(0xFF141D20),
    );
    canvas.drawCircle(
      center,
      DartboardGeometry.radiusDoubleOuter * scale,
      fill..color = const Color(0xFFF1E5C9),
    );

    const angleStep = 2 * math.pi / 20;
    final sectors = DartboardGeometry.sectors;
    final numbers = TextPainter(textDirection: TextDirection.ltr);

    for (final (index, sector) in sectors.indexed) {
      final angle = -math.pi / 2 + index * angleStep;
      final startAngle = angle - angleStep / 2;
      final neutral = index.isEven
          ? const Color(0xFF202929)
          : const Color(0xFFE4D5B3);
      final multiplier = index.isEven
          ? const Color(0xFFC65F53)
          : const Color(0xFF408D74);

      for (final (inner, outer, color) in [
        (
          DartboardGeometry.radiusOuterBull,
          DartboardGeometry.radiusTripleInner,
          neutral,
        ),
        (
          DartboardGeometry.radiusTripleInner,
          DartboardGeometry.radiusTripleOuter,
          multiplier,
        ),
        (
          DartboardGeometry.radiusTripleOuter,
          DartboardGeometry.radiusDoubleInner,
          neutral,
        ),
        (
          DartboardGeometry.radiusDoubleInner,
          DartboardGeometry.radiusDoubleOuter,
          multiplier,
        ),
      ]) {
        final path = _segment(
          center,
          inner * scale,
          outer * scale,
          startAngle,
          angleStep,
        );
        canvas.drawPath(path, fill..color = color);
        canvas.drawPath(path, wire);
      }

      numbers.text = TextSpan(
        text: '$sector',
        style: TextStyle(
          color: const Color(0xFFF5F0E6),
          fontSize: 15.5 * scale,
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      );
      numbers.layout();
      final label =
          center + Offset(math.cos(angle), math.sin(angle)) * (183 * scale);
      numbers.paint(canvas, label - numbers.size.center(Offset.zero));
    }

    numbers.dispose();
    for (final (bullRadius, color) in [
      (DartboardGeometry.radiusOuterBull, const Color(0xFF408D74)),
      (DartboardGeometry.radiusInnerBull, const Color(0xFFC65F53)),
    ]) {
      canvas.drawCircle(center, bullRadius * scale, fill..color = color);
      canvas.drawCircle(center, bullRadius * scale, wire);
    }

    const markerRadius = 8.0;
    final markers = <Offset>[];
    final markerPaint = Paint()..color = dartboardImpact;
    final borderMarker = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke;

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (final hit in turnThrows.whereType<DartThrow>()) {
      // Conversion des coordonnées cartésiennes vers l'espace canvas (Y inversé)
      final hitOffset = center + Offset(hit.x, -hit.y) * scale;
      final overlaps = markers
          .where((marker) => (hitOffset - marker).distance < markerRadius)
          .length;
      markers.add(hitOffset);

      if (overlaps == 0) {
        markerPaint.style = PaintingStyle.fill;
        borderMarker.strokeWidth = 2.5;
        canvas.drawCircle(hitOffset, markerRadius, markerPaint);
        canvas.drawCircle(hitOffset, markerRadius, borderMarker);
      } else {
        // Un anneau garde l'impact précédent visible aux mêmes coordonnées.
        final radius = markerRadius + 6 * overlaps;
        markerPaint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3;
        borderMarker.strokeWidth = 5.5;
        canvas.drawCircle(hitOffset, radius, borderMarker);
        canvas.drawCircle(hitOffset, radius, markerPaint);
      }
    }
    canvas.restore();
  }

  Path _segment(
    Offset center,
    double innerRadius,
    double outerRadius,
    double startAngle,
    double sweepAngle,
  ) {
    return Path()
      ..arcTo(
        Rect.fromCircle(center: center, radius: outerRadius),
        startAngle,
        sweepAngle,
        false,
      )
      ..arcTo(
        Rect.fromCircle(center: center, radius: innerRadius),
        startAngle + sweepAngle,
        -sweepAngle,
        false,
      )
      ..close();
  }

  @override
  bool shouldRepaint(covariant _DartboardPainter oldDelegate) {
    return !listEquals(oldDelegate.turnThrows, turnThrows);
  }
}
