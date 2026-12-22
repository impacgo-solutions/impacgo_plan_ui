import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Hand-rolled port of app.js `donutSVG(segments)` — a ring built from stacked
/// arcs (no punched-out center needed in Flutter: draw a stroked arc, not a
/// filled circle, so there's no card-color center circle to fake).
class DonutSegment {
  final double value;
  final Color color;
  const DonutSegment(this.value, this.color);
}

class DonutChart extends StatelessWidget {
  final List<DonutSegment> segments;
  final double size;
  const DonutChart({super.key, required this.segments, this.size = 108});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _DonutPainter(segments)),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<DonutSegment> segments;
  _DonutPainter(this.segments);

  @override
  void paint(Canvas canvas, Size size) {
    final total = segments.fold<double>(0, (s, seg) => s + seg.value);
    if (total <= 0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * (42 / 108);
    final strokeWidth = size.width * (16 / 108);
    final rect = Rect.fromCircle(center: center, radius: radius);
    double startAngle = -math.pi / 2;
    for (final seg in segments) {
      final sweep = (seg.value / total) * 2 * math.pi;
      final paint = Paint()
        ..color = seg.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth;
      canvas.drawArc(rect, startAngle, sweep, false, paint);
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.segments != segments;
}
