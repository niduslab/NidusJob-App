import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_gear.dart';

// Nijo's accessories, drawn on his 100×100 grid. A 1:1 port of the gear in
// the web's `Assistant/AssistantOrb.tsx` (same paths, colours and motion).
// Mascot colours are his own, not UI tokens.

const _gold = [Color(0xFFFFF4B4), Color(0xFFFBBF24), Color(0xFFB45309)];
const _teal = [Color(0xFF45E3CB), Color(0xFF0F766E), Color(0xFF09463F)];
const _metal = [Color(0xFF717A88), Color(0xFF374151), Color(0xFF111827)];
const _board = [Color(0xFF556070), Color(0xFF1F2937), Color(0xFF0B1220)];
const _cream = [Color(0xFFFFFFFF), Color(0xFFFFF6DC), Color(0xFFE6D29C)];
const _party = [Color(0xFFC9BBFE), Color(0xFF8B5CF6), Color(0xFF5B21B6)];
const _santa = [Color(0xFFF98080), Color(0xFFDC2626), Color(0xFF8A1414)];
const _fur = [Color(0xFFFFFFFF), Color(0xFFD8DEE5)];
const _flagGreen = [Color(0xFF0B8D68), Color(0xFF006A4E), Color(0xFF004D38)];
const _redBall = [Color(0xFFFF8A96), Color(0xFFF42A41), Color(0xFFA3101F)];
const _pink = [Color(0xFFFFC4DD), Color(0xFFF472B6), Color(0xFFBE2F7C)];

const _goldEdge = Color(0xFFB45309);
const _goldPale = Color(0xFFFFF4B4);
const _dark = Color(0xFF1F2937);
const _darker = Color(0xFF04070D);
const _ink = Color(0xFF0B1220);
const _band = Color(0xFF2B3340);
const _bandShine = Color(0xFF7A8494);
const _grey = Color(0xFF9CA3AF);
const _cord = Color(0xFF374151);
const _ribbon = Color(0xFF2563EB);
const _tassel = Color(0xFFF59E0B);
const _tasselShine = Color(0xFFFDE68A);
const _eidTrim = Color(0xFFD97706);
const _pole = Color(0xFF5A361C);
const _poleShine = Color(0xFFB5845A);
const _leaf = Color(0xFF15803D);
const _petalEdge = Color(0xFFF87171);
const _ekusheCore = Color(0xFF7F1D1D);
const _confetti = Color(0xFFFBBF24);
const _white = Color(0xFFFFFFFF);

Paint _radial(
  List<Color> c,
  Rect r, {
  Alignment center = const Alignment(-0.24, -0.36),
}) => Paint()
  ..shader = RadialGradient(
    center: center,
    radius: 0.7,
    colors: c,
    stops: c.length == 3 ? const [0, 0.55, 1] : null,
  ).createShader(r);

Paint _linear(
  List<Color> c,
  Rect r, {
  Alignment begin = Alignment.topCenter,
  Alignment end = Alignment.bottomCenter,
}) => Paint()
  ..shader = LinearGradient(begin: begin, end: end, colors: c).createShader(r);

Paint _fill(Color c) => Paint()..color = c;

Paint _stroke(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

Path _star(double cx, double top) => Path()
  ..moveTo(cx, top)
  ..lineTo(cx + 1.2, top + 2.7)
  ..lineTo(cx + 4.1, top + 2.9)
  ..lineTo(cx + 1.9, top + 4.8)
  ..lineTo(cx + 2.6, top + 7.7)
  ..lineTo(cx, top + 6.1)
  ..lineTo(cx - 2.6, top + 7.7)
  ..lineTo(cx - 1.9, top + 4.8)
  ..lineTo(cx - 4.1, top + 2.9)
  ..lineTo(cx - 1.2, top + 2.7)
  ..close();

/// Five petals around (0, 0), rotated by [a] degrees each.
void _flower(
  Canvas canvas,
  Offset at,
  double rx,
  double ry,
  Paint petal, {
  Paint? edge,
  Paint? core,
  double coreR = 1.1,
}) {
  canvas.save();
  canvas.translate(at.dx, at.dy);
  for (final a in const [0, 72, 144, 216, 288]) {
    canvas.save();
    canvas.rotate(a * math.pi / 180);
    final r = Rect.fromCenter(
      center: Offset(0, -ry),
      width: rx * 2,
      height: ry * 2,
    );
    canvas.drawOval(r, petal);
    if (edge != null) canvas.drawOval(r, edge);
    canvas.restore();
  }
  if (core != null) canvas.drawCircle(Offset.zero, coreR, core);
  canvas.restore();
}

// ── Behind the head ──────────────────────────────────────────────────────────

/// First interview: the headset band (behind the head).
void paintHeadsetBand(Canvas canvas) {
  canvas.drawPath(
    Path()
      ..moveTo(21, 60)
      ..cubicTo(17, 26, 83, 26, 79, 60),
    _stroke(_band, 3.2),
  );
  canvas.drawPath(
    Path()
      ..moveTo(21.6, 57)
      ..cubicTo(18.6, 29, 81.4, 29, 78.4, 57),
    _stroke(_bandShine.withValues(alpha: 0.7), 0.7),
  );
}

// ── Chest ────────────────────────────────────────────────────────────────────

/// Verified: a teal pin with a tick in place of the bow-tie knot.
void paintVerifiedPin(Canvas canvas) {
  const c = Offset(50, 88);
  canvas.drawCircle(
    c,
    4.6,
    _radial(_teal, Rect.fromCircle(center: c, radius: 4.6)),
  );
  canvas.drawCircle(c, 4.6, _stroke(_white, 1.1));
  canvas.drawPath(
    Path()
      ..moveTo(47.8, 88.2)
      ..lineTo(49.4, 89.8)
      ..lineTo(52.4, 86.6),
    _stroke(_white, 1.4),
  );
}

/// 10 applications: a red scarf over the collar.
void paintScarf(Canvas canvas) {
  final band = Path()
    ..moveTo(27, 88.5)
    ..quadraticBezierTo(50, 96.5, 73, 88.5)
    ..lineTo(74.5, 93)
    ..quadraticBezierTo(50, 101.5, 25.5, 93)
    ..close();
  canvas.drawPath(band, _radial(_santa, band.getBounds()));
  canvas.drawPath(
    Path()
      ..moveTo(28.5, 90)
      ..quadraticBezierTo(50, 97.6, 71.5, 90),
    _stroke(_white.withValues(alpha: 0.35), 0.6),
  );
  final tail = Path()
    ..moveTo(62, 93.5)
    ..lineTo(66.5, 92.4)
    ..lineTo(68.5, 101)
    ..lineTo(63.5, 101)
    ..close();
  canvas.drawPath(tail, _radial(_santa, tail.getBounds()));
}

/// A CV that scores 80+: a gold medal on a blue ribbon.
void paintMedal(Canvas canvas) {
  canvas.drawPath(
    Path()
      ..moveTo(29.5, 88)
      ..lineTo(32, 95)
      ..lineTo(34.5, 88)
      ..close(),
    _fill(_ribbon),
  );
  const c = Offset(32, 95.4);
  canvas.drawCircle(
    c,
    3.4,
    _radial(_gold, Rect.fromCircle(center: c, radius: 3.4)),
  );
  canvas.drawCircle(c, 3.4, _stroke(_goldEdge, 0.5));
  canvas.drawCircle(
    const Offset(31.1, 94.4),
    0.9,
    _fill(_white.withValues(alpha: 0.7)),
  );
}

/// First application: a gold star on the vest.
void paintStar(Canvas canvas) {
  final p = _star(68, 89.5);
  canvas.drawPath(p, _radial(_gold, p.getBounds()));
  canvas.drawPath(p, _stroke(_goldEdge, 0.5));
}

// ── Hats ─────────────────────────────────────────────────────────────────────

/// 3 interviews: a little gold crown with three jewels.
void paintCrown(Canvas canvas) {
  final p = Path()
    ..moveTo(39.5, 30)
    ..lineTo(38.5, 19.5)
    ..lineTo(44, 24.5)
    ..lineTo(50, 16.5)
    ..lineTo(56, 24.5)
    ..lineTo(61.5, 19.5)
    ..lineTo(60.5, 30)
    ..quadraticBezierTo(50, 33, 39.5, 30)
    ..close();
  canvas.drawPath(p, _radial(_gold, p.getBounds()));
  canvas.drawPath(p, _stroke(_goldEdge, 0.6));
  canvas.drawPath(
    Path()
      ..moveTo(40, 28.4)
      ..quadraticBezierTo(50, 31.2, 60, 28.4),
    _stroke(_goldPale.withValues(alpha: 0.8), 0.7),
  );
  canvas.drawCircle(
    const Offset(50, 25.6),
    1.5,
    _radial(
      _redBall,
      Rect.fromCircle(center: const Offset(50, 25.6), radius: 1.5),
    ),
  );
  for (final x in const [44.3, 55.7]) {
    canvas.drawCircle(
      Offset(x, 27),
      1.1,
      _radial(_teal, Rect.fromCircle(center: Offset(x, 27), radius: 1.1)),
    );
  }
  canvas.drawCircle(const Offset(50, 16.5), 1.2, _fill(_goldPale));
}

/// Hired: a graduation cap and a swinging gold tassel ([t] in seconds).
void paintGradCap(Canvas canvas, double t, bool anim) {
  final crown = Path()
    ..moveTo(40, 23.5)
    ..lineTo(40, 30)
    ..quadraticBezierTo(50, 33.5, 60, 30)
    ..lineTo(60, 23.5)
    ..close();
  canvas.drawPath(crown, _linear(_metal, crown.getBounds()));
  canvas.drawPath(
    Path()
      ..moveTo(27, 22.7)
      ..lineTo(50, 14.2)
      ..lineTo(73, 22.7)
      ..lineTo(50, 31.2)
      ..close(),
    _fill(_darker),
  );
  final board = Path()
    ..moveTo(27, 21)
    ..lineTo(50, 12.5)
    ..lineTo(73, 21)
    ..lineTo(50, 29.5)
    ..close();
  canvas.drawPath(
    board,
    _linear(
      _board,
      board.getBounds(),
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  );
  canvas.drawPath(board, _stroke(_ink, 0.6));
  canvas.drawPath(
    Path()
      ..moveTo(29.6, 20.6)
      ..lineTo(50, 13.3)
      ..lineTo(70.4, 20.6),
    _stroke(_white.withValues(alpha: 0.25), 0.5),
  );
  canvas.drawCircle(
    const Offset(50, 21),
    1.7,
    _radial(_gold, Rect.fromCircle(center: const Offset(50, 21), radius: 1.7)),
  );

  // Tassel: rotate [0, 8, -4, 0]° over 2.6 s around the button.
  final swing = anim ? _keys(const [0, 8, -4, 0], (t % 2.6) / 2.6) : 0.0;
  canvas.save();
  canvas.translate(50, 21);
  canvas.rotate(swing * math.pi / 180);
  canvas.translate(-50, -21);
  final cord = Path()
    ..moveTo(50, 21)
    ..quadraticBezierTo(60, 22, 66, 25)
    ..lineTo(66, 33);
  canvas.drawPath(cord, _stroke(_tassel, 1.6));
  canvas.drawPath(cord, _stroke(_tasselShine, 0.5));
  final end = Path()
    ..moveTo(64.4, 32)
    ..lineTo(67.6, 32)
    ..lineTo(68.4, 37)
    ..lineTo(63.6, 37)
    ..close();
  canvas.drawPath(end, _radial(_gold, end.getBounds()));
  canvas.restore();
}

/// Festival headwear (replaces the cap). [cap] draws his usual cap.
void paintFestivalHat(
  Canvas canvas,
  FestivalKind kind,
  double t,
  bool anim,
  bool small,
  VoidCallback cap,
) {
  switch (kind) {
    case FestivalKind.eid:
      // A white tupi.
      final tupi = Path()
        ..moveTo(38.5, 30)
        ..cubicTo(38.5, 16.5, 61.5, 16.5, 61.5, 30)
        ..close();
      canvas.drawPath(tupi, _radial(_cream, tupi.getBounds()));
      canvas.drawPath(tupi, _stroke(_eidTrim, 0.9));
      canvas.drawPath(
        Path()
          ..moveTo(39.2, 26.5)
          ..quadraticBezierTo(50, 23.5, 60.8, 26.5),
        _stroke(_eidTrim, 1.3),
      );
      if (!small) {
        // Dotted band.
        final band = Path()
          ..moveTo(42, 21.5)
          ..quadraticBezierTo(50, 19, 58, 21.5);
        for (final m in band.computeMetrics()) {
          for (var d = 0.0; d < m.length; d += 2.8) {
            canvas.drawPath(m.extractPath(d, d + 1.2), _stroke(_tassel, 0.9));
          }
        }
      }
    case FestivalKind.boishakh:
      cap();
    case FestivalKind.flag:
      // A little Bangladesh flag waving from his cap.
      cap();
      canvas.drawLine(
        const Offset(60, 28),
        const Offset(60, 6),
        _stroke(_pole, 1.4),
      );
      canvas.drawLine(
        const Offset(59.6, 28),
        const Offset(59.6, 6.5),
        _stroke(_poleShine, 0.4),
      );
      final skew = anim ? _keys(const [0, -6, 0, 5, 0], (t % 2.2) / 2.2) : 0.0;
      canvas.save();
      canvas.translate(60, 8);
      canvas.transform(
        (Matrix4.identity()..setEntry(1, 0, math.tan(skew * math.pi / 180)))
            .storage,
      );
      canvas.translate(-60, -8);
      final flag = RRect.fromRectAndRadius(
        const Rect.fromLTWH(60, 6, 16, 10),
        const Radius.circular(0.8),
      );
      canvas.drawRRect(
        flag,
        _linear(
          _flagGreen,
          flag.outerRect,
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
      );
      canvas.drawCircle(
        const Offset(67, 11),
        3.2,
        _radial(
          _redBall,
          Rect.fromCircle(center: const Offset(67, 11), radius: 3.2),
        ),
      );
      canvas.restore();
    case FestivalKind.ekushe:
      // Language Day: his cap and a red flower of remembrance on the collar.
      cap();
      if (!small) {
        _flower(
          canvas,
          const Offset(33, 92),
          1.6,
          2.2,
          _radial(_redBall, const Rect.fromLTWH(-1.6, -4.4, 3.2, 4.4)),
          core: _fill(_ekusheCore),
        );
      }
    case FestivalKind.newyear:
      final hat = Path()
        ..moveTo(41, 30)
        ..lineTo(50, 4)
        ..lineTo(59, 30)
        ..close();
      canvas.drawPath(
        hat,
        _linear(
          _party,
          hat.getBounds(),
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
      );
      final stripe = _stroke(_confetti, 1.4)..strokeCap = StrokeCap.butt;
      canvas.drawLine(const Offset(44.5, 20), const Offset(55.5, 20), stripe);
      canvas.drawLine(const Offset(46.5, 14), const Offset(53.5, 14), stripe);
      canvas.drawLine(const Offset(43, 25.5), const Offset(57, 25.5), stripe);
      final pulse = anim ? _keys(const [1, 1.25, 1], (t % 1.2) / 1.2) : 1.0;
      canvas.drawCircle(
        const Offset(50, 4),
        2.8 * pulse,
        _radial(
          _pink,
          Rect.fromCircle(center: const Offset(50, 4), radius: 2.8),
        ),
      );
    case FestivalKind.christmas:
      final hat = Path()
        ..moveTo(38, 30)
        ..cubicTo(40, 16, 56, 6, 68, 13)
        ..lineTo(62, 30)
        ..close();
      canvas.drawPath(hat, _radial(_santa, hat.getBounds()));
      final trim = RRect.fromRectAndRadius(
        const Rect.fromLTWH(36.5, 27, 27, 5.5),
        const Radius.circular(2.75),
      );
      canvas.drawRRect(trim, _linear(_fur, trim.outerRect));
      canvas.drawCircle(
        const Offset(68.5, 13),
        3.2,
        _linear(
          _fur,
          Rect.fromCircle(center: const Offset(68.5, 13), radius: 3.2),
        ),
      );
  }
}

// ── Over the eyes ────────────────────────────────────────────────────────────

/// Profile complete: round glasses.
void paintGlasses(Canvas canvas) {
  for (final cx in const [32.0, 68.0]) {
    final r = Rect.fromCircle(center: Offset(cx, 34), radius: 14);
    canvas.drawOval(
      r,
      _linear(
        [
          _white.withValues(alpha: 0.36),
          _white.withValues(alpha: 0.03),
          _white.withValues(alpha: 0.12),
        ],
        r,
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    );
    canvas.drawOval(r, _stroke(_dark, 2.2));
  }
  final shine = _stroke(_grey.withValues(alpha: 0.8), 0.7);
  canvas.drawPath(
    Path()
      ..moveTo(20.4, 27.5)
      ..arcToPoint(const Offset(28, 20.5), radius: const Radius.circular(14)),
    shine,
  );
  canvas.drawPath(
    Path()
      ..moveTo(56.4, 27.5)
      ..arcToPoint(const Offset(64, 20.5), radius: const Radius.circular(14)),
    shine,
  );
  canvas.drawPath(
    Path()
      ..moveTo(46, 32.5)
      ..quadraticBezierTo(50, 29.5, 54, 32.5),
    _stroke(_dark, 2),
  );
  canvas.drawLine(
    const Offset(24, 27),
    const Offset(28, 25),
    _stroke(_white.withValues(alpha: 0.7), 1.4),
  );
}

/// First interview: ear cups and the mic (in front).
void paintHeadsetFront(Canvas canvas) {
  for (final x in const [15.5, 76.5]) {
    final cup = RRect.fromRectAndRadius(
      Rect.fromLTWH(x, 53, 8, 13),
      const Radius.circular(4),
    );
    canvas.drawRRect(cup, _linear(_metal, cup.outerRect));
  }
  final shine = _stroke(_grey.withValues(alpha: 0.7), 0.8);
  canvas.drawLine(const Offset(17.6, 56), const Offset(17.6, 62), shine);
  canvas.drawLine(const Offset(78.6, 56), const Offset(78.6, 62), shine);
  canvas.drawPath(
    Path()
      ..moveTo(20, 64)
      ..quadraticBezierTo(22, 74, 33, 75.5),
    _stroke(_cord, 2),
  );
  canvas.drawCircle(
    const Offset(34.5, 75.5),
    2.6,
    _linear(
      _metal,
      Rect.fromCircle(center: const Offset(34.5, 75.5), radius: 2.6),
    ),
  );
}

/// Festival parts over the top of his head: Eid moon and star, Boishakh
/// flower crown.
void paintFestivalTop(Canvas canvas, FestivalKind kind, double t, bool anim) {
  if (kind == FestivalKind.eid) {
    final bob = anim ? _keys(const [0, -1.6, 0], (t % 3) / 3) : 0.0;
    canvas.save();
    canvas.translate(0, bob);
    final moon = Path()
      ..moveTo(53, -0.5)
      ..arcToPoint(
        const Offset(53, 16),
        radius: const Radius.circular(8.25),
        largeArc: true,
        clockwise: false,
      )
      ..arcToPoint(const Offset(53, -0.5), radius: const Radius.circular(11))
      ..close();
    canvas.drawPath(moon, _radial(_gold, moon.getBounds()));
    final star = Path()
      ..moveTo(57, 4.5)
      ..lineTo(57.9, 6.7)
      ..lineTo(60.2, 6.8)
      ..lineTo(58.4, 8.2)
      ..lineTo(59, 10.5)
      ..lineTo(57, 9.2)
      ..lineTo(55, 10.5)
      ..lineTo(55.6, 8.2)
      ..lineTo(53.8, 6.8)
      ..lineTo(56.1, 6.7)
      ..close();
    canvas.drawPath(star, _fill(_tasselShine));
    canvas.restore();
  } else if (kind == FestivalKind.boishakh) {
    canvas.drawPath(
      Path()
        ..moveTo(21, 19)
        ..quadraticBezierTo(50, 2, 79, 19),
      _stroke(_leaf, 1.6),
    );
    const spots = [
      (22.0, 18.5, true),
      (34.0, 11.5, false),
      (50.0, 8.5, true),
      (66.0, 11.5, false),
      (78.0, 18.5, true),
    ];
    for (var i = 0; i < spots.length; i++) {
      final (x, y, red) = spots[i];
      final sway = anim
          ? _keys([0, i.isOdd ? 8 : -8, 0], ((t + i * 0.2) % 2.4) / 2.4)
          : 0.0;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(sway * math.pi / 180);
      const petalBox = Rect.fromLTWH(-2, -5.6, 4, 5.6);
      _flower(
        canvas,
        Offset.zero,
        2,
        2.8,
        red ? _radial(_redBall, petalBox) : _linear(_fur, petalBox),
        edge: red ? null : _stroke(_petalEdge, 0.5),
        core: _radial(_gold, Rect.fromCircle(center: Offset.zero, radius: 1.5)),
        coreR: 1.5,
      );
      canvas.restore();
    }
  }
}

/// Value along evenly spaced keyframes at progress [p] (0–1), eased.
double _keys(List<double> v, double p) {
  final n = v.length - 1;
  final x = p.clamp(0.0, 1.0) * n;
  final i = x.floor().clamp(0, n - 1);
  final f = Curves.easeInOut.transform(x - i);
  return v[i] + (v[i + 1] - v[i]) * f;
}
