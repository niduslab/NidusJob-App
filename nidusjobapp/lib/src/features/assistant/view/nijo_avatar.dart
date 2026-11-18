import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_gear.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_mood.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_gear_paint.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_gear_scope.dart';

// Nijo, NidusJob's AI job assistant: a little green cricket in a cap and bow
// tie. A 1:1 port of the web's `Assistant/AssistantOrb.tsx` (same 100×100
// drawing, colours, moods and motion), so he looks the same on web and app.
// Mascot colours are his own, not UI tokens.

const _light = Color(0xFFD4F05A);
const _mid = Color(0xFF9BD13A);
const _dark = Color(0xFF6FA62A);
const _lidColor = Color(0xFF86BF33);
const _line = Color(0xFF4F7F1E);
const _mouth = Color(0xFF3A1D16);
const _white = Color(0xFFFFFFFF);
const _pupil = Color(0xFF0B1220);
const _tongue = Color(0xFFF27BA0);
const _blush = Color(0xFFFF8FB1);
const _collar = Color(0xFFF4C431);
const _vest = Color(0xFF7A4A2A);
const _bow = Color(0xFF7C6CF2);
const _bowKnot = Color(0xFF5B4BD6);
const _cap = Color(0xFF8B5A33);
const _capBrim = Color(0xFF6B4226);
const _irisStops = [Color(0xFFBDEBFF), Color(0xFF38BDF8), Color(0xFF0284C7)];
const _sparkles = [Color(0xFFFBBF24), Color(0xFF62F3B7), Color(0xFF38BDF8)];

/// How far the upper lid comes down (0 = open, 24 = shut), per mood.
const _lids = {
  NijoMood.idle: 0.0,
  NijoMood.happy: 3.0,
  NijoMood.listening: 0.0,
  NijoMood.thinking: 4.0,
  NijoMood.celebrate: 5.0,
  NijoMood.empathetic: 8.0,
  NijoMood.concerned: 5.0,
  NijoMood.surprised: 0.0,
};

/// Where the eyes look, per mood (null = straight ahead).
const _gaze = {
  NijoMood.thinking: Offset(-2.6, -3),
  NijoMood.empathetic: Offset(0, 2.4),
  NijoMood.concerned: Offset(0, 1.4),
  NijoMood.listening: Offset(0, 2.6),
};

/// One frame of Nijo: everything that moves.
class _Frame {
  final NijoMood mood;
  final double lid;
  final double cheekY;
  final Offset gaze;
  final Offset body;
  final double antennaLeft; // degrees
  final double antennaRight;

  /// Celebration sparkles: (scale, opacity) for each of the three.
  final List<(double, double)> sparkles;

  /// Seconds since start (gear motion: tassel, flag, Eid moon).
  final double t;

  /// Dance: extra lean (degrees) and the spin (1 = facing, -1 = turned).
  final double danceTilt;
  final double danceFlip;

  const _Frame({
    required this.mood,
    required this.lid,
    required this.cheekY,
    required this.gaze,
    this.body = Offset.zero,
    this.antennaLeft = 0,
    this.antennaRight = 0,
    this.sparkles = const [],
    this.t = 0,
    this.danceTilt = 0,
    this.danceFlip = 1,
  });
}

double _cheekFor(NijoMood m) => m == NijoMood.celebrate
    ? 41.5
    : m == NijoMood.happy
        ? 43
        : 47;

/// Nijo at [size] showing [mood]. Blinks, sways and reacts when [animate]
/// (and the system doesn't ask to reduce motion); otherwise a still drawing.
class NijoAvatar extends StatefulWidget {
  final double size;
  final NijoMood mood;
  final bool animate;

  /// What he wears. Null = the app's [NijoGearScope] (the user's earned
  /// items + today's festival); [NijoGear.none] = nothing extra.
  final NijoGear? gear;

  /// A dance move to play on a loop (null = none). Needs [animate].
  final DanceMove? dance;

  const NijoAvatar({
    super.key,
    this.size = 32,
    this.mood = NijoMood.idle,
    this.animate = true,
    this.gear,
    this.dance,
  });

  @override
  State<NijoAvatar> createState() => _NijoAvatarState();
}

class _NijoAvatarState extends State<NijoAvatar>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  late final ValueNotifier<_Frame> _frame =
      ValueNotifier(_still(widget.mood));

  double _t = 0; // seconds since start
  double _moodAt = 0; // when the mood last changed
  double _danceAt = 0; // when the dance move started
  NijoMood _prevMood = NijoMood.idle;

  // Lid tween (blinks are 0.06 s, mood changes 0.25 s).
  double _lidFrom = 0, _lidTo = 0, _lidAt = 0, _lidDur = 0.25;
  double _cheekFrom = 47, _cheekTo = 47;
  Offset _gazeFrom = Offset.zero, _gazeTo = Offset.zero;
  bool _blinking = false;
  Timer? _blinkTimer;
  final _rand = math.Random();

  bool get _moving =>
      widget.animate && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  static _Frame _still(NijoMood m) => _Frame(
        mood: m,
        lid: _lids[m]!,
        cheekY: _cheekFor(m),
        gaze: _gaze[m] ?? Offset.zero,
        antennaLeft: _staticAntenna(m, -1) ?? 0,
        antennaRight: _staticAntenna(m, 1) ?? 0,
      );

  @override
  void initState() {
    super.initState();
    _prevMood = widget.mood;
    _lidFrom = _lidTo = _lids[widget.mood]!;
    _cheekFrom = _cheekTo = _cheekFor(widget.mood);
    _gazeFrom = _gazeTo = _gaze[widget.mood] ?? Offset.zero;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(NijoAvatar old) {
    super.didUpdateWidget(old);
    if (old.mood != widget.mood) {
      _prevMood = old.mood;
      _moodAt = _t;
      _retarget();
    }
    if (old.dance != widget.dance) _danceAt = _t;
    _sync();
  }

  /// Starts or stops the ticker and the blinking to match [_moving].
  void _sync() {
    if (_moving) {
      if (!_ticker.isActive) _ticker.start();
      if (_blinkTimer == null) _scheduleBlink();
    } else {
      if (_ticker.isActive) _ticker.stop();
      _blinkTimer?.cancel();
      _blinkTimer = null;
      _blinking = false;
      _frame.value = _still(widget.mood);
    }
  }

  void _retarget() {
    final m = widget.mood;
    _lidFrom = _currentLid();
    _lidTo = _blinking ? 24 : _lids[m]!;
    _lidDur = _blinking ? 0.06 : 0.25;
    _lidAt = _t;
    _cheekFrom = _currentCheek();
    _cheekTo = _cheekFor(m);
    _gazeFrom = _currentGaze();
    _gazeTo = _gaze[m] ?? Offset.zero;
    if (!_moving) _frame.value = _still(m);
  }

  void _scheduleBlink() {
    _blinkTimer = Timer(
        Duration(milliseconds: 2400 + _rand.nextInt(3400)), () => _blink(true));
  }

  /// Closes the eyes for 120 ms (sometimes twice).
  void _blink(bool mayDouble) {
    if (!mounted) return;
    _blinking = true;
    _retarget();
    _blinkTimer = Timer(const Duration(milliseconds: 120), () {
      if (!mounted) return;
      _blinking = false;
      _retarget();
      if (mayDouble && _rand.nextDouble() < 0.25) {
        _blinkTimer =
            Timer(const Duration(milliseconds: 150), () => _blink(false));
      } else {
        _scheduleBlink();
      }
    });
  }

  double _progress(double from, double dur) =>
      dur <= 0 ? 1 : ((_t - from) / dur).clamp(0.0, 1.0);

  double _currentLid() =>
      _lidFrom + (_lidTo - _lidFrom) * Curves.easeOut.transform(_progress(_lidAt, _lidDur));
  double _currentCheek() =>
      _cheekFrom + (_cheekTo - _cheekFrom) * Curves.easeOut.transform(_progress(_moodAt, 0.25));
  Offset _currentGaze() =>
      Offset.lerp(_gazeFrom, _gazeTo,
          Curves.easeOutBack.transform(_progress(_moodAt, 0.4)))!;

  void _tick(Duration elapsed) {
    _t = elapsed.inMicroseconds / 1e6;
    final m = widget.mood;
    final since = _t - _moodAt;
    final s = widget.size;

    // Body: a hop to celebrate, a little shake when concerned, else a slow bob.
    Offset body;
    var tilt = 0.0, flip = 1.0;
    final dance = widget.dance == null ? null : danceSpecs[widget.dance];
    if (dance != null) {
      // A dance move on a loop (web nijoDance): hop / sway / lean / spin.
      final p = ((_t - _danceAt) % dance.dur) / dance.dur;
      body = Offset(_keys(dance.x, p) * s, _keys(dance.y, p) * s);
      tilt = _keys(dance.rotate, p);
      if (dance.flip) flip = math.cos(p * 2 * math.pi);
    } else if (m == NijoMood.celebrate && since < 0.6) {
      body = Offset(0, _keys(const [0, -0.14, 0, -0.05, 0], since / 0.6) * s);
    } else if (m == NijoMood.concerned && since < 0.6) {
      body = Offset(_keys(const [0, -0.03, 0.03, -0.02, 0], since / 0.6) * s, 0);
    } else {
      body = Offset(0, _keys(const [0, -0.025, 0], (_t % 3.6) / 3.6, ease: true) * s);
    }

    _frame.value = _Frame(
      mood: m,
      lid: _currentLid(),
      cheekY: _currentCheek(),
      gaze: _currentGaze(),
      body: body,
      antennaLeft: _antenna(-1, since),
      antennaRight: _antenna(1, since),
      sparkles: m == NijoMood.celebrate ? _sparkleFrames(since) : const [],
      t: _t,
      danceTilt: tilt,
      danceFlip: flip,
    );
  }

  /// Antenna angle (degrees) for this side and mood.
  double _antenna(int side, double since) {
    final m = widget.mood;
    final fixed = _staticAntenna(m, side);
    if (fixed != null) {
      // Ease from where it was to the held angle.
      final from = _staticAntenna(_prevMood, side) ?? 0;
      return from + (fixed - from) * Curves.easeOutBack.transform(_progress(_moodAt, 0.5));
    }
    switch (m) {
      case NijoMood.thinking:
        return _keys([0, 12.0 * side, -6.0 * side, 9.0 * side, 0], (_t % 0.9) / 0.9);
      case NijoMood.celebrate:
        // 4 runs of 0.7 s with 0.4 s between, then still.
        const run = 0.7, gap = 0.4;
        if (since >= 4 * run + 3 * gap) return 0;
        final p = since % (run + gap);
        return p > run ? 0 : _keys([0, -16.0 * side, 10.0 * side, 0], p / run);
      default:
        return _keys([0, 4.0 * side, -3.0 * side, 0], (_t % 3.4) / 3.4, ease: true);
    }
  }

  static double? _staticAntenna(NijoMood m, int side) => switch (m) {
        NijoMood.listening || NijoMood.surprised => -8.0 * side,
        NijoMood.empathetic || NijoMood.concerned => 14.0 * side,
        _ => null,
      };

  /// Three sparkles: each grows and fades over 1.1 s, 3 times, staggered.
  List<(double, double)> _sparkleFrames(double since) => [
        for (var i = 0; i < 3; i++)
          () {
            final local = since - i * 0.3;
            if (local < 0) return (0.0, 0.0);
            const cycle = 1.1 + 0.6;
            if (local >= 3 * cycle) return (0.0, 0.0);
            final p = local % cycle;
            if (p > 1.1) return (0.0, 0.0);
            final k = p / 1.1;
            return (_keys(const [0, 1.4, 0], k), _keys(const [0, 1, 0], k));
          }(),
      ];

  /// Value along evenly spaced keyframes at progress [p] (0–1).
  static double _keys(List<double> v, double p, {bool ease = false}) {
    final n = v.length - 1;
    final x = (p.clamp(0.0, 1.0)) * n;
    final i = x.floor().clamp(0, n - 1);
    var f = x - i;
    f = ease ? Curves.easeInOut.transform(f) : Curves.easeInOut.transform(f);
    return v[i] + (v[i + 1] - v[i]) * f;
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: widget.size,
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _NijoPainter(
              _frame,
              small: widget.size < 30,
              gear: widget.gear ??
                  NijoGearScope.maybeOf(context) ??
                  NijoGear.none,
              anim: _moving,
            ),
          ),
        ),
      ),
    );
  }
}

class _NijoPainter extends CustomPainter {
  final ValueNotifier<_Frame> frame;
  final bool small;
  final NijoGear gear;
  final bool anim;
  _NijoPainter(this.frame,
      {required this.small, required this.gear, required this.anim})
      : super(repaint: frame);

  @override
  void paint(Canvas canvas, Size size) {
    final f = frame.value;
    final g = gear;
    canvas.save();
    canvas.translate(f.body.dx, f.body.dy);
    if (f.danceTilt != 0 || f.danceFlip != 1) {
      // Lean around his shoulders; the spin turns him around his middle.
      canvas.translate(size.width / 2, size.height * 0.9);
      canvas.rotate(f.danceTilt * math.pi / 180);
      canvas.scale(f.danceFlip, 1);
      canvas.translate(-size.width / 2, -size.height * 0.9);
    }
    canvas.scale(size.width / 100, size.height / 100);

    Paint fill(Color c) => Paint()..color = c;
    Paint stroke(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    Shader skin(Rect r) => const RadialGradient(
          center: Alignment(-0.3, -0.44),
          radius: 0.8,
          colors: [_light, _mid, _dark],
          stops: [0, 0.55, 1],
        ).createShader(r);

    // Shoulders: yellow collar, brown vest.
    canvas.drawPath(
        Path()
          ..moveTo(22, 101)
          ..cubicTo(24, 90, 35, 85, 50, 85)
          ..cubicTo(65, 85, 76, 90, 78, 101)
          ..close(),
        fill(_collar));
    if (!small) {
      canvas.drawPath(
          Path()
            ..moveTo(22, 101)
            ..cubicTo(23, 93, 28, 88.5, 35, 86.5)
            ..lineTo(40, 101)
            ..close(),
          fill(_vest));
      canvas.drawPath(
          Path()
            ..moveTo(78, 101)
            ..cubicTo(77, 93, 72, 88.5, 65, 86.5)
            ..lineTo(60, 101)
            ..close(),
          fill(_vest));
    }

    // Antennae (rotate around where they meet the head).
    void antenna(int side, double deg) {
      final origin = Offset(side < 0 ? 43 : 57, 28);
      canvas.save();
      canvas.translate(origin.dx, origin.dy);
      canvas.rotate(deg * math.pi / 180);
      canvas.translate(-origin.dx, -origin.dy);
      final p = side < 0
          ? (Path()
            ..moveTo(43, 29)
            ..cubicTo(40, 18, 34, 10, 27, 6))
          : (Path()
            ..moveTo(57, 29)
            ..cubicTo(60, 18, 66, 11, 73, 7));
      canvas.drawPath(p, stroke(_mid, small ? 3.4 : 2.6));
      final tip = side < 0 ? const Offset(27, 6) : const Offset(73, 7);
      canvas.drawCircle(tip, small ? 3.6 : 3, fill(_light));
      canvas.drawCircle(tip, small ? 3.6 : 3, stroke(_mid, 1));
      canvas.restore();
    }

    antenna(-1, f.antennaLeft);
    antenna(1, f.antennaRight);

    // First interview: headset band, behind the head.
    if (g.headset && !small) paintHeadsetBand(canvas);

    // Head.
    final head = Rect.fromCenter(center: const Offset(50, 59), width: 60, height: 54);
    canvas.drawOval(head, Paint()..shader = skin(head));
    if (!small) {
      canvas.drawOval(
          Rect.fromCenter(center: const Offset(40, 47), width: 18, height: 10),
          fill(_white.withValues(alpha: 0.18)));
    }

    // Bow tie (over the chin).
    canvas.drawPath(
        Path()
          ..moveTo(50, 88)
          ..lineTo(40, 82.5)
          ..lineTo(40, 93.5)
          ..close(),
        fill(_bow));
    canvas.drawPath(
        Path()
          ..moveTo(50, 88)
          ..lineTo(60, 82.5)
          ..lineTo(60, 93.5)
          ..close(),
        fill(_bow));
    if (g.verifiedPin && !small) {
      paintVerifiedPin(canvas);
    } else {
      canvas.drawCircle(const Offset(50, 88), 2.6, fill(_bowKnot));
    }

    // Earned items on the chest.
    if (!small) {
      if (g.scarf) paintScarf(canvas);
      if (g.medal) paintMedal(canvas);
      if (g.star) paintStar(canvas);
    }

    // Hat, between and behind the eyes: graduation cap once hired, a
    // festival hat on the day, the crown, else his usual cap.
    void cap() {
      canvas.drawPath(
          Path()
            ..moveTo(39, 30)
            ..cubicTo(39, 19.5, 61, 19.5, 61, 30)
            ..close(),
          fill(_cap));
      canvas.drawPath(
          Path()
            ..moveTo(37.5, 30.5)
            ..quadraticBezierTo(50, 34.5, 62.5, 30.5),
          stroke(_capBrim, small ? 3 : 2.4));
      if (!small) canvas.drawCircle(const Offset(50, 20.6), 1.6, fill(_capBrim));
    }

    if (g.gradCap) {
      paintGradCap(canvas, f.t, anim);
    } else if (g.festival != null) {
      paintFestivalHat(canvas, g.festival!, f.t, anim, small, cap);
    } else if (g.crown && !small) {
      paintCrown(canvas);
    } else {
      cap();
    }

    // Eyes.
    void eye(double cx) {
      final c = Offset(cx, 34);
      final socket = Rect.fromCircle(center: c, radius: 15.5);
      canvas.drawOval(socket, Paint()..shader = skin(socket));
      canvas.drawCircle(c, 12.2, fill(_white));
      canvas.save();
      canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: 12.2)));
      final g = c + f.gaze;
      final iris = Rect.fromCircle(center: g, radius: 10.2);
      canvas.drawCircle(
          g,
          10.2,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(0, -0.1),
              radius: 0.6,
              colors: _irisStops,
              stops: [0, 0.6, 1],
            ).createShader(iris));
      canvas.drawCircle(g, f.mood == NijoMood.surprised ? 6.4 : 7.6, fill(_pupil));
      canvas.drawCircle(g + const Offset(-3, -3.4), small ? 2.6 : 2.4, fill(_white));
      if (!small) {
        canvas.drawCircle(g + const Offset(3, 3.4), 1.1,
            fill(_white.withValues(alpha: 0.85)));
      }
      // Upper lid (blink, squint, droop) and, when smiling, a cheek from below.
      canvas.drawRect(Rect.fromLTWH(cx - 13, 34 - 12.5, 26, f.lid), fill(_lidColor));
      canvas.drawRect(Rect.fromLTWH(cx - 13, f.cheekY, 26, 8), fill(_lidColor));
      canvas.restore();
    }

    eye(32);
    eye(68);

    if (!small) {
      if (g.glasses) paintGlasses(canvas);
      if (g.headset) paintHeadsetFront(canvas);
    }
    if (g.festival != null && !g.gradCap) {
      paintFestivalTop(canvas, g.festival!, f.t, anim);
    }

    // Brows (only some moods).
    final brow = stroke(_line, 2.2);
    Path q(double x0, double y0, double cx, double cy, double x1, double y1) =>
        Path()
          ..moveTo(x0, y0)
          ..quadraticBezierTo(cx, cy, x1, y1);
    switch (f.mood) {
      case NijoMood.empathetic || NijoMood.concerned:
        canvas.drawPath(q(22, 18, 30, 16, 39, 12.5), brow);
        canvas.drawPath(q(78, 18, 70, 16, 61, 12.5), brow);
      case NijoMood.surprised:
        canvas.drawPath(q(22, 15, 31, 9, 40, 14), brow);
        canvas.drawPath(q(60, 14, 69, 9, 78, 15), brow);
      case NijoMood.thinking:
        canvas.drawPath(q(60, 14.5, 69, 10, 78, 14), brow);
      default:
        break;
    }

    // Nostrils and blush.
    if (!small) {
      canvas.drawCircle(const Offset(46, 56), 1.3, fill(_line));
      canvas.drawCircle(const Offset(54, 56), 1.3, fill(_line));
      if (const {NijoMood.happy, NijoMood.celebrate, NijoMood.empathetic}
          .contains(f.mood)) {
        final blush = fill(_blush.withValues(alpha: 0.35));
        canvas.drawCircle(const Offset(27, 64), 4.2, blush);
        canvas.drawCircle(const Offset(73, 64), 4.2, blush);
      }
    }

    _mouthFor(canvas, f.mood, fill, stroke);

    // Celebration sparkles.
    if (!small && f.sparkles.isNotEmpty) {
      const at = [Offset(14, 24), Offset(86, 20), Offset(90, 56)];
      for (var i = 0; i < f.sparkles.length; i++) {
        final (scale, opacity) = f.sparkles[i];
        if (scale <= 0 || opacity <= 0) continue;
        canvas.save();
        canvas.translate(at[i].dx, at[i].dy);
        canvas.scale(scale);
        canvas.drawPath(
            Path()
              ..moveTo(0, -4)
              ..lineTo(1, -1)
              ..lineTo(4, 0)
              ..lineTo(1, 1)
              ..lineTo(0, 4)
              ..lineTo(-1, 1)
              ..lineTo(-4, 0)
              ..lineTo(-1, -1)
              ..close(),
            fill(_sparkles[i].withValues(alpha: opacity.clamp(0.0, 1.0))));
        canvas.restore();
      }
    }

    canvas.restore();
  }

  void _mouthFor(Canvas canvas, NijoMood mood, Paint Function(Color) fill,
      Paint Function(Color, double) stroke) {
    final line = stroke(_mouth, small ? 3.4 : 2.6);
    Path q(double x0, double y0, double cx, double cy, double x1, double y1) =>
        Path()
          ..moveTo(x0, y0)
          ..quadraticBezierTo(cx, cy, x1, y1);
    // "M a b Q c d e f Q g h i j Z" — a closed two-curve shape.
    Path q2(List<double> v) => Path()
      ..moveTo(v[0], v[1])
      ..quadraticBezierTo(v[2], v[3], v[4], v[5])
      ..quadraticBezierTo(v[6], v[7], v[8], v[9])
      ..close();
    // "M a b Q c d e f L g h Q i j k l Z" — the teeth strip.
    Path teeth(List<double> v) => Path()
      ..moveTo(v[0], v[1])
      ..quadraticBezierTo(v[2], v[3], v[4], v[5])
      ..lineTo(v[6], v[7])
      ..quadraticBezierTo(v[8], v[9], v[10], v[11])
      ..close();

    switch (mood) {
      case NijoMood.thinking:
        canvas.drawPath(q(47, 71, 53, 68.5, 59, 71), line);
      case NijoMood.empathetic:
        canvas.drawPath(q(42, 71, 50, 75, 58, 71), line);
      case NijoMood.listening:
        canvas.drawPath(q(40, 69, 50, 76, 60, 69), line);
      case NijoMood.concerned:
        canvas.drawPath(
            Path()
              ..moveTo(39, 72)
              ..quadraticBezierTo(44.5, 68, 50, 72)
              ..quadraticBezierTo(55.5, 76, 61, 72),
            line);
      case NijoMood.surprised:
        canvas.drawOval(
            Rect.fromCenter(center: const Offset(50, 71), width: 10, height: 12),
            fill(_mouth));
      case NijoMood.happy || NijoMood.celebrate:
        final big = mood == NijoMood.celebrate;
        canvas.drawPath(
            q2(big
                ? const [30, 63, 50, 92, 70, 63, 50, 70, 30, 63]
                : const [32, 64, 50, 87, 68, 64, 50, 70, 32, 64]),
            fill(_mouth));
        if (!small) {
          canvas.drawPath(
              teeth(big
                  ? const [35, 65.5, 50, 71, 65, 65.5, 64, 68.5, 50, 74, 36, 68.5]
                  : const [36, 66, 50, 71, 64, 66, 63, 68.5, 50, 73, 37, 68.5]),
              fill(_white));
          canvas.drawOval(
              Rect.fromCenter(
                  center: Offset(50, big ? 79 : 76.5),
                  width: big ? 17 : 14,
                  height: big ? 8 : 6.4),
              fill(_tongue));
        }
      case NijoMood.idle:
        canvas.drawPath(
            q2(const [34, 65, 50, 82, 66, 65, 50, 70.5, 34, 65]), fill(_mouth));
        if (!small) {
          canvas.drawPath(
              teeth(const [38, 66.5, 50, 70.5, 62, 66.5, 61, 68.5, 50, 72.5, 39, 68.5]),
              fill(_white));
          canvas.drawOval(
              Rect.fromCenter(center: const Offset(50, 74.5), width: 12, height: 5.2),
              fill(_tongue));
        }
    }
  }

  @override
  bool shouldRepaint(_NijoPainter old) =>
      old.frame != frame ||
      old.small != small ||
      old.gear != gear ||
      old.anim != anim;
}
