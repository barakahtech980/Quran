import 'dart:math';

import 'package:flutter/material.dart';

/// Eight-pointed Islamic star drawn as three nested outlines.
class StarPainter extends CustomPainter {
  final Color color;
  final double progress;

  StarPainter({required this.color, this.progress = 1});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    for (var layer = 0; layer < 3; layer++) {
      final r = size.width / 2 * (1 - layer * 0.18) * progress;
      final path = Path();
      for (var i = 0; i < 16; i++) {
        final rad = i.isEven ? r : r * 0.72;
        final ang = -pi / 2 + i * pi / 8 + layer * pi / 16;
        final p = c + Offset(cos(ang) * rad, sin(ang) * rad);
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      path.close();
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withOpacity(color.opacity * (1 - layer * 0.3))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant StarPainter old) =>
      old.progress != progress || old.color != color;
}
