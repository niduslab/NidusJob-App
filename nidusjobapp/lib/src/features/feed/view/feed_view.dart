import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/auth/model/user_model.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/provider/job_provider.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_detail_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/recommended_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/profile/model/profile_model.dart';
import 'package:nidusjob_mobile/src/features/profile/provider/profile_provider.dart';
import 'package:nidusjob_mobile/src/features/profile/view/profile_view.dart';
import 'package:nidusjob_mobile/src/features/search/view/search_sheet.dart';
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
                                  photoUrl: profileData?.profileImage,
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
                        // ── Search bar ──
                        RotatingSearchBar(
                          onTap: () => SearchSheet.show(context),
                        ),
                        const SizedBox(height: 24),
                        // ── Quick actions ──
                        const _QuickActionsSection(),
                        const SizedBox(height: 24),
                        // ── AI Resume promotional banner ──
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
                        // ── Recommended for You section ──
                        const SizedBox(height: 32),
                        _RecommendedSection(),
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
  final String? photoUrl;
  final VoidCallback onTap;

  const _ProfileRingMenu({
    required this.progress,
    required this.initial,
    this.photoUrl,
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

  Widget get _fallbackChild => _isComplete
      ? const Icon(Icons.check_rounded, color: AppColors.primary, size: 20)
      : Text(widget.initial,
          style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryDark));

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
                        child: widget.photoUrl != null
                            ? ClipOval(
                                child: Image.network(
                                  widget.photoUrl!,
                                  width: 40,
                                  height: 40,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => _fallbackChild,
                                ),
                              )
                            : Center(child: _fallbackChild),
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

// ── Quick actions section ─────────────────────────────────────────────────────

class _QuickActionsSection extends StatelessWidget {
  const _QuickActionsSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Actions',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF0A1F24),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ActionItem(
              icon: Icons.star_outline_rounded,
              label: 'Suggest\nJobs',
              onTap: () => context.push(RecommendedJobsView.routePath),
            ),
            _ActionItem(
              icon: Icons.bookmark_border_rounded,
              label: 'Saved\nJobs',
              onTap: () {},
            ),
            _ActionItem(
              icon: Icons.assignment_turned_in_outlined,
              label: 'Applied\nJobs',
              onTap: () {},
            ),
            _ActionItem(
              icon: Icons.open_in_new_rounded,
              label: 'External\nJobs',
              onTap: () {},
            ),
          ],
        ),
      ],
    );
  }
}

class _ActionItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: const Color(0xFFF5F8F7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.primary, size: 28),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF6B7280),
                fontWeight: FontWeight.w500,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Recommended for You section ───────────────────────────────────────────────

class _RecommendedSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jobsAsync = ref.watch(recommendedJobsProvider);

    return jobsAsync.maybeWhen(
      orElse: () => const SizedBox.shrink(),
      data: (jobs) {
        if (jobs.isEmpty) return const SizedBox.shrink();
        return Builder(builder: (ctx) {
          final size = MediaQuery.sizeOf(ctx);
          final cardW = (size.width * 0.68).clamp(200.0, 270.0);
          final cardH = (size.height * 0.28).clamp(100.0, 245.0);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Recommended for You',
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87)),
                  GestureDetector(
                    onTap: () => context.push(RecommendedJobsView.routePath),
                    child: Text('See All',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey.shade500)),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: cardH,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  itemCount: jobs.length,
                  itemBuilder: (ctx, i) => _FeedJobCard(
                    job: jobs[i],
                    ref: ref,
                    cardWidth: cardW,
                    cardHeight: cardH,
                    onTap: () => context.push(
                      JobDetailView.routePath,
                      extra: jobs[i],
                    ),
                  ),
                ),
              ),
            ],
          );
        });
      },
    );
  }
}

// ── Horizontal job card (feed) ────────────────────────────────────────────────

class _FeedJobCard extends StatelessWidget {
  final JobModel job;
  final WidgetRef ref;
  final VoidCallback onTap;
  final double cardWidth;
  final double cardHeight;

  const _FeedJobCard({
    required this.job,
    required this.ref,
    required this.onTap,
    required this.cardWidth,
    required this.cardHeight,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: cardWidth,
        height: cardHeight,
        margin: const EdgeInsets.only(right: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    shape: BoxShape.circle,
                  ),
                  child: ClipOval(
                    child: job.companyLogoUrl != null
                        ? Image.network(
                            job.companyLogoUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                _fallback(job.company),
                          )
                        : _fallback(job.company),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(job.company,
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Icon(Icons.location_on_outlined,
                              size: 13, color: Colors.grey.shade500),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(job.location,
                                style: TextStyle(
                                    color: Colors.grey.shade500,
                                    fontSize: 12),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => ref
                      .read(recommendedJobsProvider.notifier)
                      .toggleSave(job.id),
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: job.isSaved
                          ? AppColors.background
                          : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      job.isSaved
                          ? Icons.bookmark
                          : Icons.bookmark_border,
                      color: job.isSaved
                          ? AppColors.primaryDark
                          : Colors.grey.shade500,
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(job.title,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87),
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Text(job.jobType,
                style:
                    TextStyle(fontSize: 12, color: Colors.grey.shade500),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
            if (job.matchPercent != null) ...[
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('AI Match',
                      style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey.shade500,
                          fontWeight: FontWeight.w600)),
                  Text('${job.matchPercent}%',
                      style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800)),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: job.matchPercent! / 100,
                  minHeight: 5,
                  backgroundColor: Colors.grey.shade100,
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _fallback(String company) => Center(
        child: Text(
            company.isNotEmpty ? company[0].toUpperCase() : '?',
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: AppColors.primaryDark)),
      );
}

