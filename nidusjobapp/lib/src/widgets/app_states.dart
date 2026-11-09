import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';

/// Shared list states from the design system: empty, error, skeleton
/// loading, and the first-load stagger. Use these instead of per-screen
/// spinners and grey icons so every list behaves the same.

/// Empty state: 72px `brand50` circle with a `brand950` icon, a title saying
/// what is missing, one line saying what to do, at most one action.
class AppEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.s32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.brand50,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32, color: AppColors.brand950),
            ),
            const SizedBox(height: AppSpacing.s16),
            Text(title, textAlign: TextAlign.center, style: AppText.title),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.s8),
              Text(message!,
                  textAlign: TextAlign.center,
                  style: AppText.body.copyWith(color: AppColors.muted)),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.s16),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Error state with a retry button.
class AppErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const AppErrorState({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.s32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.errorSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.wifi_off_rounded,
                  size: 32, color: AppColors.errorText),
            ),
            const SizedBox(height: AppSpacing.s16),
            Text("Couldn't load this",
                textAlign: TextAlign.center, style: AppText.title),
            const SizedBox(height: AppSpacing.s8),
            Text(message,
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(color: AppColors.muted)),
            const SizedBox(height: AppSpacing.s16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

/// A `sunken` block that shimmers slowly (1.2 s) — skeleton building brick.
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final BorderRadius radius;

  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius = AppRadius.smAll,
  });

  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(color: AppColors.sunken, borderRadius: radius),
    );
    if (AppMotion.reduced(context)) return box;
    return box
        .animate(onPlay: (c) => c.repeat())
        .shimmer(duration: 1200.ms, color: AppColors.surface.withValues(alpha: 0.7));
  }
}

/// Skeleton shaped like [JobCard] — shown while a job list loads.
class JobCardSkeleton extends StatelessWidget {
  const JobCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.s12),
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SkeletonBox(width: 48, height: 48),
              SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 180, height: 14),
                    SizedBox(height: AppSpacing.s8),
                    SkeletonBox(width: 110, height: 12),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: AppSpacing.s16),
          Row(
            children: [
              SkeletonBox(width: 64, height: 22),
              SizedBox(width: AppSpacing.s8),
              SkeletonBox(width: 72, height: 22),
              SizedBox(width: AppSpacing.s8),
              SkeletonBox(width: 56, height: 22),
            ],
          ),
          SizedBox(height: AppSpacing.s12),
          SkeletonBox(width: 160, height: 12),
        ],
      ),
    );
  }
}

/// A list of [count] job-card skeletons with the screen's padding.
class JobListSkeleton extends StatelessWidget {
  final int count;
  final EdgeInsets padding;

  const JobListSkeleton({
    super.key,
    this.count = 4,
    this.padding = const EdgeInsets.fromLTRB(
        AppSpacing.s16, AppSpacing.s12, AppSpacing.s16, 0),
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: padding,
      itemCount: count,
      itemBuilder: (_, _) => const JobCardSkeleton(),
    );
  }
}

/// First-load entrance for list items: fade in + rise 8px, 30 ms apart, first
/// 8 items only, and only the FIRST time each item appears (not when it is
/// scrolled back into view or the list rebuilds). Keep one per screen state.
class FirstLoadStagger {
  final Set<Object> _seen = {};

  /// Clears memory so the next load animates again (e.g. after a new search).
  void reset() => _seen.clear();

  Widget wrap(BuildContext context, Object id, int index, Widget child) {
    if (!_seen.add(id) || index >= 8 || AppMotion.reduced(context)) {
      return child;
    }
    return child
        .animate(delay: AppMotion.stagger * index)
        .fadeIn(duration: AppMotion.base, curve: AppMotion.enter)
        .moveY(begin: 8, end: 0, duration: AppMotion.base, curve: AppMotion.enter);
  }
}
