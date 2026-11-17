import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';

/// Background of the Home hero, as on the web Home hero: a soft mint wash
/// (light green edges, near-white middle), thin wave lines that draw in and
/// out, and small mint dots that pulse. It fades into the page canvas at the
/// bottom. With reduced motion everything stands still.
class HomeHeroBackdrop extends StatefulWidget {
  const HomeHeroBackdrop({super.key});

  @override
  State<HomeHeroBackdrop> createState() => _HomeHeroBackdropState();
}

class _HomeHeroBackdropState extends State<HomeHeroBackdrop>
    with SingleTickerProviderStateMixin {
  // Web: each wave draws in and out over 6 s.
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );
  bool _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = AppMotion.reduced(context);
    if (_still) {
      _ctrl.stop();
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.heroMintEdge,
                    AppColors.heroMintMid,
                    AppColors.heroMintCenter,
                    AppColors.heroMintMid,
                    AppColors.heroMintEdge,
                  ],
                  stops: [0, 0.18, 0.5, 0.82, 1],
                ),
              ),
            ),
            CustomPaint(painter: _HeroWavesPainter(_ctrl, still: _still)),
            // Melt into the page below.
            Align(
              alignment: Alignment.bottomCenter,
              child: SizedBox(
                height: 48,
                width: double.infinity,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.canvas.withValues(alpha: 0),
                        AppColors.canvas,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroWavesPainter extends CustomPainter {
  final Animation<double> t;
  final bool still;

  _HeroWavesPainter(this.t, {required this.still}) : super(repaint: t);

  static const _lines = 6;
  static const _gap = 6.0;

  // (x, y, radius, opacity, pulses per 6 s) — x, y as parts of the size.
  static const _dots = [
    (0.07, 0.20, 4.0, 0.8, 5),
    (0.30, 0.06, 3.0, 0.7, 4),
    (0.95, 0.45, 4.5, 0.8, 4),
    (0.05, 0.72, 4.0, 0.7, 3),
    (0.90, 0.88, 5.0, 0.8, 3),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = AppColors.heroWave.withValues(alpha: 0.7);

    for (var i = 0; i < _lines; i++) {
      final o = i * _gap;
      // Bottom-left S-curves, rising to the right.
      final left = Path()
        ..moveTo(-0.1 * w, 0.90 * h + o)
        ..cubicTo(
          0.25 * w,
          0.58 * h + o,
          0.40 * w,
          1.00 * h + o,
          0.80 * w,
          0.66 * h + o,
        );
      // Top-right S-curves, falling to the left.
      final right = Path()
        ..moveTo(1.1 * w, 0.10 * h + o)
        ..cubicTo(
          0.78 * w,
          0.40 * h + o,
          0.62 * w,
          0.02 * h + o,
          0.22 * w,
          0.30 * h + o,
        );
      _drawWave(canvas, left, stroke, i * 0.05);
      _drawWave(canvas, right, stroke, 0.025 + i * 0.05);
    }

    final dot = Paint()..color = AppColors.heroDot;
    for (final (x, y, r, op, pulses) in _dots) {
      final s = still
          ? 0.5
          : (math.sin(2 * math.pi * t.value * pulses) + 1) / 2;
      dot.color = AppColors.heroDot.withValues(alpha: op * (0.6 + 0.4 * s));
      canvas.drawCircle(Offset(x * w, y * h), r * (0.9 + 0.25 * s), dot);
    }
  }

  /// Draws the line in from its start, then erases it from its start
  /// (web stroke-dashoffset 800 → 0 → -800). Still: the whole line.
  void _drawWave(Canvas canvas, Path path, Paint paint, double delay) {
    if (still) {
      canvas.drawPath(path, paint);
      return;
    }
    final p = (t.value + 1 - delay) % 1;
    for (final m in path.computeMetrics()) {
      final len = m.length;
      final part = p < 0.5
          ? m.extractPath(0, len * p * 2)
          : m.extractPath(len * (p - 0.5) * 2, len);
      canvas.drawPath(part, paint);
    }
  }

  @override
  bool shouldRepaint(_HeroWavesPainter old) => old.still != still;
}
