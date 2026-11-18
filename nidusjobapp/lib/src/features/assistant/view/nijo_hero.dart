import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_gear.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_mood.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_avatar.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_gear_scope.dart';

// Nijo on the welcome screen — a port of the web's `Assistant/NijoHero.tsx`:
// two dashed orbits with glowing moons, he drops in with a bounce, cheers
// (rings + confetti), says hello in a typed speech bubble, and reacts when
// tapped. Effect colours are the web's own.

const _mintMoon = Color(0xFF62F3B7);
// Podium (web AssistantWelcome Podium).
const _podiumTop = [Color(0xFFFFFFFF), Color(0xFFEFFCF5), Color(0xFFC6EEDB)];
const _podiumSides = [Color(0xFFBCE6D2), Color(0xFFABDDC6), Color(0xFF99D3B9)];
const _podiumShadow = Color(0xFF003D37);
const _cyanMoon = Color(0xFF22D3EE);
const _confetti = [
  Color(0xFF62F3B7),
  Color(0xFF22D3EE),
  Color(0xFFFBBF24),
  Color(0xFF9BD13A),
  Color(0xFF7C6CF2),
];

/// What Nijo says when he's tapped.
const _pokes = [
  'Hehe, that tickles!',
  'Ask me anything about your job search.',
  'I can apply for you — just say the word.',
  'Psst… try “Find jobs that match me”.',
  'আমি বাংলাও বুঝি!',
];

enum _Stage { arrive, cheer, talk }

class NijoHero extends StatefulWidget {
  final double size;
  final String name;

  /// The user is typing: Nijo listens.
  final bool listening;

  const NijoHero({
    super.key,
    this.size = 104,
    this.name = '',
    this.listening = false,
  });

  /// Room above Nijo for the speech bubble.
  static const bubbleSpace = 56.0;

  /// The outer orbit reaches this far past Nijo on each side.
  static const orbitReach = 30.0;

  @override
  State<NijoHero> createState() => _NijoHeroState();
}

class _NijoHeroState extends State<NijoHero> with TickerProviderStateMixin {
  // One 60 s loop drives both orbits (12 s and 20 s both divide it).
  late final AnimationController _orbit =
      AnimationController(vsync: this, duration: const Duration(seconds: 60));
  // The drop-in spring (overshoots, so unbounded).
  late final AnimationController _drop = AnimationController.unbounded(vsync: this);
  // The landing burst (rings + confetti).
  late final AnimationController _burst = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1250));

  _Stage _stage = _Stage.arrive;
  int _line = 0;
  int _poke = -1;
  bool _poking = false;
  bool _pressed = false;
  final _timers = <Timer>[];
  bool _started = false;

  bool get _reduce => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// On festival days he greets for the day first (web festivalLine).
  List<String> get _hello {
    final dressed = NijoGearScope.maybeOf(context)?.festival != null;
    final festival = dressed ? festivalOn()?.greeting : null;
    return [
      ?festival,
      "Hi${widget.name.isEmpty ? '' : ' ${widget.name}'}! I'm Nijo.",
      'What shall we do today?',
    ];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) {
      _syncOrbit();
      return;
    }
    _started = true;
    if (_reduce) {
      _stage = _Stage.talk;
      _drop.value = 1;
      return;
    }
    _syncOrbit();
    _drop.animateWith(SpringSimulation(
      const SpringDescription(mass: 0.9, stiffness: 240, damping: 11),
      0,
      1,
      0,
    ));
    _after(650, () {
      setState(() => _stage = _Stage.cheer);
      _burst.forward(from: 0);
    });
    _after(1700, () {
      setState(() => _stage = _Stage.talk);
      // One line every 2.8 s, ending on "What shall we do today?".
      for (var i = 1; i < _hello.length; i++) {
        _after(2800 * i, () => setState(() => _line = i));
      }
    });
  }

  void _syncOrbit() {
    if (_reduce) {
      _orbit.stop();
    } else if (!_orbit.isAnimating) {
      _orbit.repeat();
    }
  }

  void _after(int ms, VoidCallback run) {
    _timers.add(Timer(Duration(milliseconds: ms), () {
      if (mounted) run();
    }));
  }

  void _tap() {
    setState(() {
      _poke++;
      _poking = true;
    });
    _after(900, () => setState(() => _poking = false));
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    _orbit.dispose();
    _drop.dispose();
    _burst.dispose();
    super.dispose();
  }

  NijoMood get _mood {
    if (_poking) return NijoMood.celebrate;
    if (_stage == _Stage.arrive) return NijoMood.surprised;
    if (_stage == _Stage.cheer) return NijoMood.celebrate;
    if (widget.listening) return NijoMood.listening;
    return NijoMood.idle;
  }

  String? get _text {
    if (_poke >= 0) return _pokes[_poke % _pokes.length];
    if (_stage == _Stage.talk) {
      final lines = _hello;
      // Animations off: straight to the last line.
      return lines[_reduce ? lines.length - 1 : _line.clamp(0, lines.length - 1)];
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final box = size + NijoHero.orbitReach * 2;
    final text = _text;

    return SizedBox(
      height: NijoHero.bubbleSpace + box,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          // The podium he lands on (stays put while he drops in).
          Positioned(
            top: NijoHero.bubbleSpace + box / 2 + size * 0.32,
            child: IgnorePointer(
              child: SizedBox(
                width: size * 1.9,
                height: size * 0.5,
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _PodiumPainter(_orbit, glow: !_reduce),
                  ),
                ),
              ),
            ),
          ),
          // Nijo + orbits, dropping in.
          Positioned(
            top: NijoHero.bubbleSpace,
            child: AnimatedBuilder(
              animation: _drop,
              builder: (context, child) {
                final v = _drop.value;
                return Opacity(
                  opacity: v.clamp(0.0, 1.0),
                  child: Transform.translate(
                    offset: Offset(0, (1 - v) * -140),
                    child: Transform.scale(scale: 0.55 + 0.45 * v, child: child),
                  ),
                );
              },
              child: SizedBox.square(
                dimension: box,
                child: Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: _OrbitsPainter(_orbit, size: size),
                        ),
                      ),
                    ),
                    if (_stage == _Stage.cheer || _burst.isAnimating)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(painter: _BurstPainter(_burst)),
                        ),
                      ),
                    Semantics(
                      button: true,
                      label: 'Say hi to Nijo',
                      child: GestureDetector(
                        onTapDown: (_) => setState(() => _pressed = true),
                        onTapCancel: () => setState(() => _pressed = false),
                        onTapUp: (_) {
                          setState(() => _pressed = false);
                          _tap();
                        },
                        child: AnimatedRotation(
                          turns: _pressed && !_reduce ? -6 / 360 : 0,
                          duration: AppMotion.fast,
                          child: AnimatedScale(
                            scale: _pressed && !_reduce ? 0.9 : 1,
                            duration: AppMotion.fast,
                            curve: Curves.easeOutBack,
                            child: NijoAvatar(size: size, mood: _mood),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Speech bubble above him.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: NijoHero.bubbleSpace - 6,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: AnimatedSwitcher(
                duration: AppMotion.base,
                switchInCurve: Curves.easeOutBack,
                transitionBuilder: (child, a) => FadeTransition(
                  opacity: a,
                  child: ScaleTransition(
                    scale: Tween(begin: 0.9, end: 1.0).animate(a),
                    alignment: Alignment.bottomCenter,
                    child: child,
                  ),
                ),
                child: text == null
                    ? const SizedBox.shrink()
                    : _SpeechBubble(key: ValueKey(text), text: text, typed: !_reduce),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// White bubble with a tail pointing down at Nijo; types its text in.
class _SpeechBubble extends StatefulWidget {
  final String text;
  final bool typed;
  const _SpeechBubble({super.key, required this.text, required this.typed});

  @override
  State<_SpeechBubble> createState() => _SpeechBubbleState();
}

class _SpeechBubbleState extends State<_SpeechBubble> {
  late int _count = widget.typed ? 0 : widget.text.length;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.typed) {
      _timer = Timer.periodic(const Duration(milliseconds: 28), (t) {
        if (_count >= widget.text.length) {
          t.cancel();
          return;
        }
        setState(() => _count++);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final border = AppColors.brand950.withValues(alpha: 0.12);
    return Semantics(
      liveRegion: true,
      label: widget.text,
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Container(
            constraints: const BoxConstraints(maxWidth: 260),
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s12, vertical: AppSpacing.s8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: const BorderRadius.all(Radius.circular(14)),
              border: Border.all(color: border),
              boxShadow: AppShadows.card,
            ),
            // Full text laid out invisibly so the bubble doesn't grow while typing.
            child: Stack(
              children: [
                Opacity(
                  opacity: 0,
                  child: Text(widget.text, style: _style, maxLines: 2),
                ),
                Text(widget.text.substring(0, _count),
                    style: _style, maxLines: 2),
              ],
            ),
          ),
          // Tail.
          Positioned(
            bottom: -5,
            child: Transform.rotate(
              angle: -math.pi / 4,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  border: Border(
                    left: BorderSide(color: border),
                    bottom: BorderSide(color: border),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static final _style = AppText.label.copyWith(
      color: AppColors.title, fontWeight: FontWeight.w600, height: 1.4);
}

/// Two dashed orbits with a glowing moon each: mint every 12 s, cyan the other
/// way every 20 s.
class _OrbitsPainter extends CustomPainter {
  final Animation<double> loop;
  final double size;
  _OrbitsPainter(this.loop, {required this.size}) : super(repaint: loop);

  @override
  void paint(Canvas canvas, Size box) {
    final c = box.center(Offset.zero);
    final t = loop.value * 60; // seconds into the 60 s loop
    _orbit(canvas, c, size / 2 + 15, t / 12, 8, _mintMoon);
    _orbit(canvas, c, size / 2 + 30, -t / 20, 6, _cyanMoon);
  }

  void _orbit(Canvas canvas, Offset c, double r, double turns, double dot,
      Color color) {
    // Dashed ring.
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.brand950.withValues(alpha: 0.14);
    final dashes = (2 * math.pi * r / 6).floor();
    final step = 2 * math.pi / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), i * step,
          step * 0.55, false, ring);
    }
    // Moon: starts at the top, glows.
    final a = -math.pi / 2 + turns * 2 * math.pi;
    final p = c + Offset(math.cos(a), math.sin(a)) * r;
    canvas.drawCircle(
        p,
        dot,
        Paint()
          ..color = color.withValues(alpha: 0.55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    canvas.drawCircle(
        p,
        dot / 2,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.3, -0.3),
            colors: [AppColors.surface, color],
            stops: const [0, 0.6],
          ).createShader(Rect.fromCircle(center: p, radius: dot / 2)));
  }

  @override
  bool shouldRepaint(_OrbitsPainter old) => old.size != size;
}

/// When Nijo lands: two rings spread out and 14 bits of confetti fly off.
class _BurstPainter extends CustomPainter {
  final Animation<double> t;
  _BurstPainter(this.t) : super(repaint: t);

  @override
  void paint(Canvas canvas, Size box) {
    final c = box.center(Offset.zero) + Offset(0, box.height * 0.05);
    final ms = t.value * 1250;

    for (var i = 0; i < 2; i++) {
      final p = ((ms - i * 120) / 900).clamp(0.0, 1.0);
      if (p <= 0 || p >= 1) continue;
      final e = Curves.easeOut.transform(p);
      final scale = 0.3 + (1.9 + i * 0.5 - 0.3) * e;
      canvas.drawCircle(
          c,
          60 * scale,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = _mintMoon.withValues(alpha: 0.7 * (0.9 * (1 - e))));
    }

    final p = (ms / 1100).clamp(0.0, 1.0);
    if (p >= 1) return;
    final e = Curves.easeOut.transform(p);
    for (var i = 0; i < 14; i++) {
      final angle = i / 14 * math.pi * 2;
      final pos = c +
          Offset(math.cos(angle) * (80 + (i % 3) * 18),
                  math.sin(angle) * (70 + (i % 4) * 12)) *
              e;
      final s = i % 3 == 0 ? 8.0 : 6.0;
      final paint = Paint()
        ..color = _confetti[i % 5].withValues(alpha: 1 - e);
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(200 * math.pi / 180 * e);
      final r = Rect.fromCenter(center: Offset.zero, width: s, height: s);
      if (i.isOdd) {
        canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(2)), paint);
      } else {
        canvas.drawOval(r, paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => false;
}

/// A mint stand with stacked rims and a softly pulsing mint ring (web
/// Podium): a shadow, the top, then the ring.
class _PodiumPainter extends CustomPainter {
  final Animation<double> t;
  final bool glow;
  _PodiumPainter(this.t, {required this.glow}) : super(repaint: t);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height * 0.62;
    final top = Rect.fromLTWH(0, 0, w, h);

    // Soft shadow under it.
    canvas.drawOval(
      Rect.fromLTWH(w * 0.04, h * 0.6, w * 0.92, h * 0.85),
      Paint()
        ..color = _podiumShadow.withValues(alpha: 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    // Rims: three stacked edges (web box-shadow 2 / 4 / 6px).
    for (var i = _podiumSides.length - 1; i >= 0; i--) {
      canvas.drawOval(top.shift(Offset(0, 2.0 * (i + 1))),
          Paint()..color = _podiumSides[i]);
    }
    // Top.
    canvas.drawOval(
      top,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, -0.36),
          radius: 1.0,
          colors: _podiumTop,
          stops: [0, 0.55, 1],
        ).createShader(top),
    );
    // Glowing ring, pulsing 0.45 -> 1 -> 0.45 over 2.8 s.
    final p = glow ? (t.value * 60 % 2.8) / 2.8 : 0.5;
    final a = 0.45 + 0.55 * (0.5 - 0.5 * math.cos(p * 2 * math.pi));
    final ring = top.deflate(7).inflate(0).translate(0, 0);
    final inner = Rect.fromLTRB(ring.left + 7, ring.top, ring.right - 7, ring.bottom);
    canvas.drawOval(
      inner,
      Paint()
        ..color = _mintMoon.withValues(alpha: a * 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawOval(
      inner,
      Paint()
        ..color = _mintMoon.withValues(alpha: a * 0.95)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_PodiumPainter old) => old.glow != glow;
}
