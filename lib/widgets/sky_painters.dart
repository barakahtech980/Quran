import 'dart:math';

import 'package:flutter/material.dart';

/// Twinkling stars. [t] goes 0..1 and repeats.
class NightSkyPainter extends CustomPainter {
  final double t;
  final Color color;

  static final List<List<double>> _stars = _make();

  NightSkyPainter({required this.t, this.color = Colors.white});

  static List<List<double>> _make() {
    final r = Random(11);
    // x, y, size, phase, speed
    return List.generate(
      70,
      (_) => [r.nextDouble(), r.nextDouble(), 0.8 + r.nextDouble() * 2.2, r.nextDouble(), 1 + r.nextInt(3).toDouble()],
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in _stars) {
      final a = 0.25 + 0.75 * (0.5 + 0.5 * sin(2 * pi * (t * s[4] + s[3])));
      final p = Paint()..color = color.withOpacity(a.clamp(0.0, 1.0));
      final c = Offset(s[0] * size.width, s[1] * size.height * 0.8);
      canvas.drawCircle(c, s[2], p);
      if (s[2] > 2.4) {
        final l = s[2] * 3.2 * a;
        final line = Paint()
          ..color = color.withOpacity(a * 0.6)
          ..strokeWidth = 0.8;
        canvas.drawLine(c.translate(-l, 0), c.translate(l, 0), line);
        canvas.drawLine(c.translate(0, -l), c.translate(0, l), line);
      }
    }
  }

  @override
  bool shouldRepaint(covariant NightSkyPainter old) => old.t != t;
}

/// Slowly rotating layers of eight-pointed stars.
class MandalaPainter extends CustomPainter {
  final double t;
  final Color color;

  MandalaPainter({required this.t, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final base = size.width / 2;
    for (var layer = 0; layer < 4; layer++) {
      final r = base * (1 - layer * 0.16);
      final dir = layer.isEven ? 1 : -1;
      final rot = dir * t * 2 * pi * (0.5 + layer * 0.25);
      final path = Path();
      for (var i = 0; i < 16; i++) {
        final rad = i.isEven ? r : r * 0.74;
        final a = -pi / 2 + i * pi / 8 + rot;
        final p = c + Offset(cos(a) * rad, sin(a) * rad);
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
          ..style = PaintingStyle.stroke
          ..strokeWidth = layer == 0 ? 2.2 : 1.4
          ..color = color.withOpacity(color.opacity * (1 - layer * 0.18)),
      );
    }
    canvas.drawCircle(
      c,
      base * 1.02,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = color.withOpacity(color.opacity * 0.6),
    );
  }

  @override
  bool shouldRepaint(covariant MandalaPainter old) => old.t != t;
}

/// A mosque skyline with a crescent, drawn along the bottom of [size].
class MosquePainter extends CustomPainter {
  final double t;

  MosquePainter({required this.t});

  void _crescent(Canvas canvas, Offset c, double r, Paint paint) {
    final outer = Path()..addOval(Rect.fromCircle(center: c, radius: r));
    final cut = Path()..addOval(Rect.fromCircle(center: c.translate(r * 0.42, -r * 0.1), radius: r * 0.82));
    canvas.drawPath(Path.combine(PathOperation.difference, outer, cut), paint);
  }

  void _dome(Canvas canvas, double cx, double baseY, double r, double bodyH, Paint fill) {
    canvas.drawRect(Rect.fromLTWH(cx - r * 0.86, baseY - bodyH, r * 1.72, bodyH), fill);
    final dome = Path()
      ..moveTo(cx - r, baseY - bodyH)
      ..arcToPoint(Offset(cx + r, baseY - bodyH), radius: Radius.circular(r), clockwise: true)
      ..close();
    canvas.drawPath(dome, fill);
    canvas.drawLine(
      Offset(cx, baseY - bodyH - r),
      Offset(cx, baseY - bodyH - r - r * 0.35),
      Paint()
        ..color = fill.color
        ..strokeWidth = 2.5,
    );
  }

  void _minaret(Canvas canvas, double cx, double baseY, double w, double h, Paint fill, Paint gold) {
    canvas.drawRect(Rect.fromLTWH(cx - w / 2, baseY - h, w, h), fill);
    canvas.drawRect(Rect.fromLTWH(cx - w * 0.85, baseY - h * 0.72, w * 1.7, w * 0.35), fill);
    final cap = Path()
      ..moveTo(cx - w * 0.75, baseY - h)
      ..lineTo(cx, baseY - h - w * 2.2)
      ..lineTo(cx + w * 0.75, baseY - h)
      ..close();
    canvas.drawPath(cap, fill);
    _crescent(canvas, Offset(cx, baseY - h - w * 2.9), w * 0.55, gold);
    // lit window
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - w * 0.14, baseY - h * 0.55, w * 0.28, w * 0.7),
        Radius.circular(w * 0.14),
      ),
      gold,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final fill = Paint()..color = const Color(0xFF021510);
    final far = Paint()..color = const Color(0xFF053323).withOpacity(0.9);
    final gold = Paint()..color = const Color(0xFFEAD48F).withOpacity(0.55 + 0.4 * (0.5 + 0.5 * sin(2 * pi * t)));
    final baseY = h;

    // far skyline
    _dome(canvas, w * 0.18, baseY, w * 0.1, h * 0.12, far);
    _dome(canvas, w * 0.84, baseY, w * 0.11, h * 0.13, far);

    // minarets
    _minaret(canvas, w * 0.07, baseY, w * 0.03, h * 0.62, fill, gold);
    _minaret(canvas, w * 0.93, baseY, w * 0.03, h * 0.62, fill, gold);
    _minaret(canvas, w * 0.26, baseY, w * 0.022, h * 0.42, fill, gold);
    _minaret(canvas, w * 0.74, baseY, w * 0.022, h * 0.42, fill, gold);

    // main building
    _dome(canvas, w * 0.5, baseY, w * 0.19, h * 0.34, fill);
    _dome(canvas, w * 0.34, baseY, w * 0.085, h * 0.2, fill);
    _dome(canvas, w * 0.66, baseY, w * 0.085, h * 0.2, fill);
    canvas.drawRect(Rect.fromLTWH(w * 0.24, baseY - h * 0.16, w * 0.52, h * 0.16), fill);
    _crescent(canvas, Offset(w * 0.5, baseY - h * 0.34 - w * 0.19 - w * 0.07), w * 0.028, gold);

    // glowing arched windows
    for (final x in [0.42, 0.46, 0.5, 0.54, 0.58]) {
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(w * x - w * 0.009, baseY - h * 0.27, w * 0.018, h * 0.1),
          topLeft: Radius.circular(w * 0.009),
          topRight: Radius.circular(w * 0.009),
        ),
        gold,
      );
    }
    canvas.drawRect(Rect.fromLTWH(0, baseY - 2, w, 2), fill);
  }

  @override
  bool shouldRepaint(covariant MosquePainter old) => old.t != t;
}
