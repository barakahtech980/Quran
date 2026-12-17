import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'star_painter.dart';

/// Emerald gradient with faint Islamic stars. Used behind page headers.
class PatternHeader extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius? borderRadius;

  const PatternHeader({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.zero,
      child: Container(
        decoration: const BoxDecoration(gradient: AppTheme.headerGradient),
        child: Stack(
          children: [
            Positioned(
              right: -60,
              top: -50,
              child: CustomPaint(
                size: const Size(220, 220),
                painter: StarPainter(color: Colors.white.withOpacity(0.10)),
              ),
            ),
            Positioned(
              left: -70,
              bottom: -80,
              child: CustomPaint(
                size: const Size(200, 200),
                painter: StarPainter(color: AppTheme.gold.withOpacity(0.18)),
              ),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}
