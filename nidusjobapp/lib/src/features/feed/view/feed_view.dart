import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/auth/model/user_model.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/profile/model/profile_model.dart';
import 'package:nidusjob_mobile/src/features/profile/provider/profile_provider.dart';
import 'package:nidusjob_mobile/src/features/profile/view/profile_view.dart';
import 'package:nidusjob_mobile/src/widgets/floating_nav_bar.dart';

class FeedView extends ConsumerWidget {
  const FeedView({super.key});

  static const routePath = '/';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).whenOrNull(data: (u) => u);
    final profile = ref.watch(profileProvider);
    final profileData = profile.asData?.value;
    final completionFraction =
        ((profileData?.profileCompleted ?? 0) / 100.0).clamp(0.0, 1.0);
    final firstName = (profileData?.fullName ?? user?.name ?? '')
        .split(' ')
        .first
        .isNotEmpty
        ? (profileData?.fullName ?? user?.name ?? '').split(' ').first
        : 'there';
    final initial = _initial(user, profileData);

    return Scaffold(
      backgroundColor: Colors.white,
      extendBody: true,
      bottomNavigationBar: const SafeArea(child: FloatingNavBar(currentIndex: 0)),
      body: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Stack(
          children: [
            // ── Dark green header background ──
            Container(
              height: 270,
              width: double.infinity,
              color: AppColors.primaryDark,
            ),
            // ── Decorative circle ──
            Positioned(
              top: -60,
              right: -80,
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withValues(alpha: 0.12),
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Header content ──
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding:
                        const EdgeInsets.fromLTRB(24, 18, 24, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  RichText(
                                    text: TextSpan(
                                      children: [
                                        TextSpan(
                                          text: 'Hi, ',
                                          style: TextStyle(
                                            color: Colors.white
                                                .withValues(alpha: 0.75),
                                            fontSize: 17,
                                          ),
                                        ),
                                        TextSpan(
                                          text: firstName,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 17,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Find your dream job',
                                    style: TextStyle(
                                      color: Colors.white
                                          .withValues(alpha: 0.5),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              children: [
                                _ProfileRingMenu(
                                  progress: completionFraction,
                                  initial: initial,
                                  onTap: () =>
                                      context.go(ProfileView.routePath),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        const Text(
                          'Job Hunting?\nLet AI\nHandle it.',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            height: 1.18,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 34),
                      ],
                    ),
                  ),
                ),
                // ── White content card ──
                Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(32),
                      topRight: Radius.circular(32),
                    ),
                  ),
                  child: Padding(
                    padding:
                        const EdgeInsets.fromLTRB(20, 28, 20, 120),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // AI Resume promotional banner
                        GestureDetector(
                          onTap: () =>
                              context.go(ProfileView.routePath),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  AppColors.primaryDarkest,
                                  AppColors.primaryDark,
                                  AppColors.primary,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary
                                      .withValues(alpha: 0.3),
                                  blurRadius: 12,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Get 3x more interviews.',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          height: 1.2,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'AI analyzes your resume to match top employer criteria.',
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.85),
                                          fontSize: 12,
                                          height: 1.5,
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      Container(
                                        padding:
                                            const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 8),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.bolt,
                                                color:
                                                    AppColors.primaryDark,
                                                size: 14),
                                            SizedBox(width: 4),
                                            Text(
                                              'One Click Resume',
                                              style: TextStyle(
                                                color:
                                                    AppColors.primaryDark,
                                                fontWeight:
                                                    FontWeight.w800,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Icon(
                                  Icons.psychology_rounded,
                                  color:
                                      Colors.white.withValues(alpha: 0.25),
                                  size: 60,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _initial(UserModel? user, ProfileModel? profile) {
    final name = profile?.fullName ?? user?.name ?? '';
    return name.isNotEmpty ? name[0].toUpperCase() : 'U';
  }
}

// ── Profile ring menu (auto-expanding) ───────────────────────────────────────

class _ProfileRingMenu extends StatefulWidget {
  final double progress;
  final String initial;
  final VoidCallback onTap;

  const _ProfileRingMenu({
    required this.progress,
    required this.initial,
    required this.onTap,
  });

  @override
  State<_ProfileRingMenu> createState() => _ProfileRingMenuState();
}

class _ProfileRingMenuState extends State<_ProfileRingMenu>
    with TickerProviderStateMixin {
  late AnimationController _fillCtrl;
  late Animation<double> _fillAnim;
  late AnimationController _expandCtrl;
  late Animation<double> _expandAnim;

  bool get _isComplete => widget.progress >= 1.0;

  @override
  void initState() {
    super.initState();
    _fillCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400));
    _fillAnim = CurvedAnimation(parent: _fillCtrl, curve: Curves.easeOutCubic);
    _fillCtrl.forward();

    _expandCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 450));
    _expandAnim =
        CurvedAnimation(parent: _expandCtrl, curve: Curves.easeOutCubic);

    if (!_isComplete) {
      Future.delayed(const Duration(milliseconds: 800), () async {
        if (!mounted) return;
        await _expandCtrl.forward();
        await Future.delayed(const Duration(seconds: 4));
        if (!mounted) return;
        await _expandCtrl.reverse();
      });
    }
  }

  @override
  void dispose() {
    _fillCtrl.dispose();
    _expandCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: Listenable.merge([_fillAnim, _expandAnim]),
        builder: (context, child) {
          final t = _expandAnim.value;
          final accent = _isComplete ? AppColors.primary : const Color(0xFFFFB84D);
          final percent = (widget.progress * 100).round();
          return Container(
            height: 52,
            padding: EdgeInsets.only(left: t * 16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: t),
              borderRadius: BorderRadius.circular(26),
              boxShadow: t > 0.1
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12 * t),
                        blurRadius: 16 * t,
                        offset: Offset(0, 4 * t),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Text panel expands leftward — no collision with logout
                ClipRect(
                  child: Align(
                    alignment: Alignment.centerRight,
                    widthFactor: t,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 4, right: 8),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text(
                            'Complete profile',
                            style: TextStyle(
                              color: Colors.black87,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              height: 1.1,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            softWrap: false,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$percent% — get better matches',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              height: 1.1,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            softWrap: false,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: 52,
                  height: 52,
                  child: CustomPaint(
                    painter: _RingProgressPainter(
                      progress: _fillAnim.value * widget.progress,
                      ringColor: accent,
                    ),
                    child: Center(
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: _isComplete
                              ? Icon(Icons.check_rounded,
                                  color: AppColors.primary, size: 20)
                              : Text(
                                  widget.initial,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _RingProgressPainter extends CustomPainter {
  final double progress;
  final Color ringColor;

  _RingProgressPainter({required this.progress, required this.ringColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 2;
    const strokeW = 3.0;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW,
    );

    if (progress <= 0) return;

    final rect = Rect.fromCircle(center: center, radius: radius);
    final sweepAngle = 2 * math.pi * progress;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweepAngle,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.round
        ..color = ringColor,
    );
  }

  @override
  bool shouldRepaint(_RingProgressPainter old) =>
      progress != old.progress || ringColor != old.ringColor;
}

