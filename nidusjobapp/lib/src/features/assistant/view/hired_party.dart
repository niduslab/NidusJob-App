import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_extras_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_gear.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_mood.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/assistant_view.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_avatar.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_gear_scope.dart';
import 'package:nidusjob_mobile/src/features/referrals/provider/referral_provider.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens the full-screen "You got hired!" moment (web HiredParty).
Future<void> showHiredParty(BuildContext context, JourneyHired hired) =>
    showGeneralDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: false,
      barrierLabel: 'You got hired',
      transitionDuration: AppMotion.slow,
      pageBuilder: (_, _, _) => HiredParty(hired: hired),
      transitionBuilder: (_, a, _, child) =>
          FadeTransition(opacity: a, child: child),
    );

/// The "Hired!" moment: confetti, Nijo celebrating in his new graduation
/// cap, then share the win (with the referral link) or get salary tips.
class HiredParty extends StatefulWidget {
  final JourneyHired hired;
  const HiredParty({super.key, required this.hired});

  @override
  State<HiredParty> createState() => _HiredPartyState();
}

class _HiredPartyState extends State<HiredParty> {
  bool _sharing = false;

  void _close() => Navigator.of(context).pop();

  void _salaryTips() {
    final router = GoRouter.of(context);
    final h = widget.hired;
    _close();
    router.push(
      AssistantView.location(
        ask:
            'I got an offer for ${h.jobTitle} at ${h.company}. '
            'Is the salary fair, and how do I negotiate?',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.reduced(context);
    return Material(
      color: AppColors.brand950,
      child: Stack(
        children: [
          if (!reduced) const Positioned.fill(child: ConfettiRain()),
          SafeArea(
            child: Stack(
              children: [
                Positioned(
                  top: AppSpacing.s8,
                  right: AppSpacing.s8,
                  child: IconButton(
                    tooltip: 'Close',
                    onPressed: _close,
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.surface,
                    ),
                  ),
                ),
                Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.s16,
                      56,
                      AppSpacing.s16,
                      AppSpacing.s24,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: AnimatedSwitcher(
                        duration: AppMotion.slow,
                        child: _sharing
                            ? ShareWin(
                                key: const ValueKey('share'),
                                hired: widget.hired,
                                onBack: () => setState(() => _sharing = false),
                              )
                            : _Party(
                                key: const ValueKey('party'),
                                hired: widget.hired,
                                onShare: () => setState(() => _sharing = true),
                                onSalary: _salaryTips,
                                onClose: _close,
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Party extends StatelessWidget {
  final JourneyHired hired;
  final VoidCallback onShare;
  final VoidCallback onSalary;
  final VoidCallback onClose;

  const _Party({
    super.key,
    required this.hired,
    required this.onShare,
    required this.onSalary,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    const white = AppColors.surface;
    return Semantics(
      liveRegion: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _DancingNijo(size: 110),
          const SizedBox(height: AppSpacing.s16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.auto_awesome,
                size: 16,
                color: AppColors.mint400,
              ),
              const SizedBox(width: AppSpacing.s8),
              Text(
                'CONGRATULATIONS',
                style: AppText.label.copyWith(
                  color: AppColors.mint400,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.6,
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              const Icon(
                Icons.auto_awesome,
                size: 16,
                color: AppColors.mint400,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            'You got hired!',
            textAlign: TextAlign.center,
            style: AppText.display.copyWith(color: white),
          ),
          const SizedBox(height: AppSpacing.s12),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: hired.jobTitle,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const TextSpan(text: ' at '),
                TextSpan(
                  text: hired.company,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            textAlign: TextAlign.center,
            style: AppText.subtitle.copyWith(
              color: white.withValues(alpha: 0.9),
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: AppSpacing.s4),
          Text(
            "Nijo earned his graduation cap — he's so proud of you.",
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(color: white.withValues(alpha: 0.7)),
          ),
          const SizedBox(height: AppSpacing.s24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.icon(
              onPressed: onShare,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.mint400,
                foregroundColor: AppColors.brand950,
              ),
              icon: const Icon(Icons.share_rounded, size: 18),
              label: const Text('Share your win'),
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton(
              onPressed: onSalary,
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.transparent,
                foregroundColor: white,
                side: BorderSide(color: white.withValues(alpha: 0.45)),
              ),
              child: const Text('Get salary tips'),
            ),
          ),
          const SizedBox(height: AppSpacing.s4),
          TextButton(
            onPressed: onClose,
            style: TextButton.styleFrom(
              foregroundColor: white.withValues(alpha: 0.75),
            ),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

/// Nijo in everything he earned plus his new graduation cap, dancing a new
/// move every 5.2 s (web routine). Still when motion is off.
class _DancingNijo extends StatefulWidget {
  final double size;
  const _DancingNijo({required this.size});

  @override
  State<_DancingNijo> createState() => _DancingNijoState();
}

class _DancingNijoState extends State<_DancingNijo> {
  static const _routine = [
    DanceMove.hooray,
    DanceMove.disco,
    DanceMove.spin,
    DanceMove.kick,
    DanceMove.robot,
    DanceMove.sidestep,
    DanceMove.wave,
  ];
  int _step = 0;
  Timer? _next;

  @override
  void initState() {
    super.initState();
    _next = Timer.periodic(const Duration(milliseconds: 5200), (_) {
      if (mounted) setState(() => _step++);
    });
  }

  @override
  void dispose() {
    _next?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.reduced(context);
    final gear = (NijoGearScope.maybeOf(context) ?? NijoGear.none).copyWith(
      gradCap: true,
    );
    return NijoAvatar(
      size: widget.size,
      mood: NijoMood.celebrate,
      gear: gear,
      dance: reduced ? null : _routine[_step % _routine.length],
    );
  }
}

// ── Share ────────────────────────────────────────────────────────────────────

/// The share card (picture with the referral link) + Share / Facebook /
/// LinkedIn / Copy text, as on the web.
class ShareWin extends ConsumerStatefulWidget {
  final JourneyHired hired;
  final VoidCallback onBack;
  const ShareWin({super.key, required this.hired, required this.onBack});

  @override
  ConsumerState<ShareWin> createState() => _ShareWinState();
}

class _ShareWinState extends ConsumerState<ShareWin> {
  final _cardKey = GlobalKey();
  bool _busy = false;

  String get _link {
    final l = ref.watch(referralDashboardProvider).value?.link ?? '';
    return l.isNotEmpty ? l : 'https://nidusjob.com';
  }

  String get _text =>
      'I got hired as ${widget.hired.jobTitle} at ${widget.hired.company}! '
      'Found it with NidusJob and Nijo. Find yours:';

  Future<void> _share() async {
    setState(() => _busy = true);
    try {
      final box =
          _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      final image = await box?.toImage(pixelRatio: 3);
      final bytes = await image?.toByteData(format: ui.ImageByteFormat.png);
      final files = <XFile>[];
      if (bytes != null) {
        final dir = await getTemporaryDirectory();
        final f = File('${dir.path}/nidusjob-hired.png');
        await f.writeAsBytes(bytes.buffer.asUint8List());
        files.add(XFile(f.path, mimeType: 'image/png'));
      }
      final text = '$_text $_link';
      if (files.isEmpty) {
        await Share.share(text, subject: 'I got hired!');
      } else {
        await Share.shareXFiles(files, text: text, subject: 'I got hired!');
      }
    } catch (_) {
      if (mounted) context.showErrorSnackBar("Couldn't share the picture.");
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _open(String url) =>
      launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: '$_text $_link'));
    if (mounted) context.showCopiedSnackBar('Copied — paste it anywhere');
  }

  @override
  Widget build(BuildContext context) {
    const white = AppColors.surface;
    final link = _link;
    final outlined = OutlinedButton.styleFrom(
      backgroundColor: Colors.transparent,
      foregroundColor: white,
      side: BorderSide(color: white.withValues(alpha: 0.4)),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Share your win',
          textAlign: TextAlign.center,
          style: AppText.headline.copyWith(color: white),
        ),
        const SizedBox(height: AppSpacing.s16),
        RepaintBoundary(
          key: _cardKey,
          child: HiredShareCard(hired: widget.hired, link: link),
        ),
        const SizedBox(height: AppSpacing.s8),
        Text(
          'Your card carries your referral link: friends who join through it '
          'count for your Refer & Earn rewards.',
          style: AppText.caption.copyWith(color: white.withValues(alpha: 0.7)),
        ),
        const SizedBox(height: AppSpacing.s16),
        SizedBox(
          height: 48,
          child: FilledButton.icon(
            onPressed: _busy ? null : _share,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.mint400,
              foregroundColor: AppColors.brand950,
            ),
            icon: const Icon(Icons.share_rounded, size: 18),
            label: Text(_busy ? 'Making your picture…' : 'Share'),
          ),
        ),
        const SizedBox(height: AppSpacing.s8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                style: outlined,
                onPressed: () => _open(
                  'https://www.facebook.com/sharer/sharer.php'
                  '?u=${Uri.encodeComponent(link)}'
                  '&quote=${Uri.encodeComponent(_text)}',
                ),
                child: const Text('Facebook'),
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            Expanded(
              child: OutlinedButton(
                style: outlined,
                onPressed: () => _open(
                  'https://www.linkedin.com/sharing/share-offsite/'
                  '?url=${Uri.encodeComponent(link)}',
                ),
                child: const Text('LinkedIn'),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s8),
        Row(
          children: [
            TextButton.icon(
              onPressed: _copy,
              style: TextButton.styleFrom(foregroundColor: white),
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: const Text('Copy text'),
            ),
            const Spacer(),
            TextButton(
              onPressed: widget.onBack,
              style: TextButton.styleFrom(
                foregroundColor: white.withValues(alpha: 0.75),
              ),
              child: const Text('Back'),
            ),
          ],
        ),
      ],
    );
  }
}

/// The picture people share (1200×630 like the web card): Nijo in his cap,
/// "I got hired!", the job, and the referral link.
class HiredShareCard extends StatelessWidget {
  final JourneyHired hired;
  final String link;
  const HiredShareCard({super.key, required this.hired, required this.link});

  @override
  Widget build(BuildContext context) {
    const white = AppColors.surface;
    final shownLink = link.replaceFirst(RegExp(r'^https?://(www\.)?'), '');
    return AspectRatio(
      aspectRatio: 1200 / 630,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.brand900,
          borderRadius: AppRadius.lgAll,
          border: Border.all(color: white.withValues(alpha: 0.15)),
        ),
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: SizedBox(
            width: 340,
            height: 178,
            child: Row(
              children: [
                NijoAvatar(
                  size: 96,
                  mood: NijoMood.happy,
                  animate: false,
                  // Everything earned + the graduation cap, no festival hat.
                  gear: (NijoGearScope.maybeOf(context) ?? NijoGear.none)
                      .copyWith(gradCap: true, noFestival: true),
                ),
                const SizedBox(width: AppSpacing.s16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'I GOT HIRED!',
                        style: AppText.micro.copyWith(
                          color: AppColors.mint400,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s4),
                      Text(
                        hired.jobTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.title.copyWith(color: white),
                      ),
                      Text(
                        'at ${hired.company}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.label.copyWith(
                          color: white.withValues(alpha: 0.85),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s12),
                      Text(
                        'Found it with NidusJob + Nijo',
                        style: AppText.micro.copyWith(
                          color: white.withValues(alpha: 0.7),
                        ),
                      ),
                      Text(
                        shownLink,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.micro.copyWith(
                          color: AppColors.mint200,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Confetti ─────────────────────────────────────────────────────────────────

/// Confetti falling over the whole screen (web Rain), on a loop.
class ConfettiRain extends StatefulWidget {
  const ConfettiRain({super.key});

  @override
  State<ConfettiRain> createState() => _ConfettiRainState();
}

class _ConfettiRainState extends State<ConfettiRain>
    with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();
  late final List<_Piece> _pieces = _makePieces();

  static const _colors = [
    AppColors.mint400,
    AppColors.warning,
    AppColors.brand600,
    AppColors.aiGlowOrange,
    AppColors.mint200,
    AppColors.surface,
  ];

  List<_Piece> _makePieces() {
    final r = math.Random(7);
    return List.generate(60, (i) {
      return _Piece(
        x: r.nextDouble(),
        phase: r.nextDouble(),
        speed: 0.8 + r.nextDouble() * 0.6,
        size: 6 + r.nextDouble() * 7,
        spin: (r.nextDouble() - 0.5) * 12,
        drift: (i.isEven ? 1 : -1) * (10 + r.nextDouble() * 30),
        round: r.nextDouble() > 0.6,
        color: _colors[i % _colors.length],
      );
    });
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(painter: _RainPainter(_t, _pieces)),
    ),
  );
}

class _Piece {
  final double x, phase, speed, size, spin, drift;
  final bool round;
  final Color color;
  const _Piece({
    required this.x,
    required this.phase,
    required this.speed,
    required this.size,
    required this.spin,
    required this.drift,
    required this.round,
    required this.color,
  });
}

class _RainPainter extends CustomPainter {
  final Animation<double> t;
  final List<_Piece> pieces;
  _RainPainter(this.t, this.pieces) : super(repaint: t);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final p in pieces) {
      final f = (t.value * p.speed + p.phase) % 1;
      final y = -20 + f * (size.height + 40);
      final x = p.x * size.width + math.sin(f * math.pi * 2) * p.drift;
      paint.color = p.color;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(f * p.spin);
      if (p.round) {
        canvas.drawCircle(Offset.zero, p.size / 2, paint);
      } else {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: p.size,
            height: p.size * 0.45,
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_RainPainter old) => false;
}
