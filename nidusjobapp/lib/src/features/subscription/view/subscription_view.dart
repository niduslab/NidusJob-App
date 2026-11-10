import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/offers/view/offer_widgets.dart';
import 'package:nidusjob_mobile/src/features/subscription/model/subscription_model.dart';
import 'package:nidusjob_mobile/src/features/subscription/provider/subscription_provider.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/plans_view.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';

class SubscriptionView extends ConsumerStatefulWidget {
  static const routePath = '/settings/subscription';

  const SubscriptionView({super.key});

  @override
  ConsumerState<SubscriptionView> createState() => _SubscriptionViewState();
}

class _SubscriptionViewState extends ConsumerState<SubscriptionView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(subscriptionProvider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(subscriptionProvider);
    void retry() => ref.read(subscriptionProvider.notifier).refresh();

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: const AppHeader(title: 'My subscription', showBell: false),
      body: async.when(
        loading: () => const _SubscriptionSkeleton(),
        error: (err, _) => AppErrorState(message: err.toString(), onRetry: retry),
        data: (model) {
          if (model == null) {
            return AppErrorState(
              message: "We couldn't load your subscription. Check your "
                  'connection and try again.',
              onRetry: retry,
            );
          }
          return _buildContent(model);
        },
      ),
    );
  }

  Widget _buildContent(CurrentSubscriptionModel model) {
    final sub = model.subscription;
    final plans = ref.watch(plansProvider).asData?.value ?? [];
    final nextPlan = sub != null ? _findNextPlan(sub, plans) : null;

    return ListView(
      // Room for the global chat bubble + system nav bar so the last
      // credit cards can scroll fully into view.
      padding: EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s16,
          AppSpacing.s16, 80 + MediaQuery.viewPaddingOf(context).bottom),
      children: [
        // ── Plan Card ────────────────────────────────────────────────────
        if (sub != null) ...[
          _PlanCard(sub: sub),
          if (sub.scheduledPlan != null) ...[
            const SizedBox(height: AppSpacing.s12),
            _ScheduledDowngradeBanner(
              targetName: sub.scheduledPlan!.tierDisplay.isNotEmpty
                  ? sub.scheduledPlan!.tierDisplay
                  : sub.scheduledPlan!.tier,
              effectiveDate: sub.endDate,
              onCancel: _cancelScheduledDowngrade,
            ),
          ],
          if (sub.isActive && !sub.isInGracePeriod) ...[
            const SizedBox(height: AppSpacing.s4),
            _CancelSubscriptionButton(
              onCancel: () => _confirmCancel(context),
            ),
            const SizedBox(height: AppSpacing.s4),
          ] else
            const SizedBox(height: AppSpacing.s12),
          _UsageCard(sub: sub),
          if (sub.plan.features.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s12),
            _FeaturesCard(features: sub.plan.features),
          ],
          if (nextPlan != null) ...[
            const SizedBox(height: AppSpacing.s12),
            _UpgradeBannerCard(nextPlan: nextPlan),
          ],
          const SizedBox(height: AppSpacing.s24),
        ] else ...[
          const _NoSubscriptionCard(),
          const SizedBox(height: AppSpacing.s24),
        ],

        // ── Credits ──────────────────────────────────────────────────────
        const _SectionLabel('Credits'),
        _CreditsGrid(credits: model.credits),
      ],
    );
  }

  Future<void> _cancelScheduledDowngrade() async {
    final messenger = ScaffoldMessenger.of(context);
    final err =
        await ref.read(subscriptionProvider.notifier).cancelDowngrade();
    if (!mounted) return;
    err != null
        ? messenger.showErrorSnackBar(err)
        : messenger.showSuccessSnackBar('Scheduled downgrade cancelled');
  }

  Future<void> _confirmCancel(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    // Own dialog (not confirmDestructive): its "Cancel" button would sit
    // next to "Cancel subscription" and read ambiguously.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel subscription?'),
        content: const Text(
            'You will lose access to premium features at the end of the '
            'billing period.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            style: TextButton.styleFrom(foregroundColor: AppColors.title),
            child: const Text('Keep subscription'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.errorText),
            child: const Text('Cancel subscription'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      final err =
          await ref.read(subscriptionProvider.notifier).cancelSubscription();
      if (err != null) {
        messenger.showErrorSnackBar(err);
      } else {
        messenger.showSuccessSnackBar('Subscription cancelled successfully');
      }
    }
  }

  static SubscriptionPlan? _findNextPlan(
      ActiveSubscriptionModel sub, List<SubscriptionPlan> plans) {
    const tierOrder = {'basic': 0, 'standard': 1, 'professional': 2};
    final currentOrder = tierOrder[sub.plan.tier] ?? -1;
    if (currentOrder < 0) return null;

    final candidates = plans
        .where((p) =>
            p.billingCycle == sub.plan.billingCycle &&
            (tierOrder[p.tier] ?? -1) > currentOrder)
        .toList();
    if (candidates.isEmpty) return null;

    candidates.sort((a, b) =>
        (tierOrder[a.tier] ?? 99).compareTo(tierOrder[b.tier] ?? 99));
    return candidates.first;
  }
}

// ── Plan Card ─────────────────────────────────────────────────────────────────

/// Current plan as a flat `brand950` banner: white name, `mint200` numbers,
/// status chip (active = success, ending soon / grace = warning,
/// expired / cancelled = error).
class _PlanCard extends StatelessWidget {
  final ActiveSubscriptionModel sub;
  const _PlanCard({required this.sub});

  @override
  Widget build(BuildContext context) {
    final isGrace = sub.isInGracePeriod;
    final endingSoon = sub.isActive && !isGrace && sub.remainingDays <= 7;
    final (String label, AppTone tone, IconData icon) = isGrace
        ? ('Grace period', AppTone.warning, Icons.schedule_rounded)
        : endingSoon
            ? (
                sub.remainingDays <= 0
                    ? 'Ends today'
                    : 'Ends in ${sub.remainingDays} day${sub.remainingDays == 1 ? '' : 's'}',
                AppTone.warning,
                Icons.schedule_rounded
              )
            : sub.isActive
                ? (
                    sub.statusDisplay.isNotEmpty ? sub.statusDisplay : 'Active',
                    AppTone.success,
                    Icons.check_circle_rounded
                  )
                : (
                    sub.statusDisplay.isNotEmpty ? sub.statusDisplay : 'Expired',
                    AppTone.error,
                    Icons.error_outline_rounded
                  );
    final amount = double.tryParse(sub.amountPaid) ?? 0;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.s24),
      decoration: const BoxDecoration(
        color: AppColors.brand950,
        borderRadius: AppRadius.lgAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sub.plan.tierDisplay,
                      style: AppText.headline.copyWith(color: AppColors.surface),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sub.plan.billingCycleDisplay,
                      style: AppText.label.copyWith(
                          color: AppColors.surface.withValues(alpha: 0.75)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              AppStatusChip(label: label, tone: tone, icon: icon),
            ],
          ),
          const SizedBox(height: AppSpacing.s24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                  flex: 5,
                  child: _PlanStat(
                      label: 'Expires', value: _fmtDate(sub.endDate))),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                  flex: 3,
                  child: _PlanStat(
                      label: 'Days left', value: '${sub.remainingDays}')),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                flex: 4,
                child: _PlanStat(
                    label: 'Amount paid',
                    value: amount == 0 ? 'Free' : taka(amount)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PlanStat extends StatelessWidget {
  final String label, value;
  const _PlanStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: AppText.caption
                .copyWith(color: AppColors.surface.withValues(alpha: 0.75))),
        const SizedBox(height: 2),
        Text(value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.subtitle.copyWith(color: AppColors.mint200)),
      ],
    );
  }
}

// ── Usage Card ────────────────────────────────────────────────────────────────

class _UsageCard extends StatelessWidget {
  final ActiveSubscriptionModel sub;
  const _UsageCard({required this.sub});

  @override
  Widget build(BuildContext context) {
    final total = sub.plan.jobLimit > 0 ? sub.plan.jobLimit : 1;
    final used = sub.jobsUsed;
    final progress = (used / total).clamp(0.0, 1.0);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Job posts', style: AppText.subtitle),
              Text(
                '$used / ${sub.plan.jobLimit}',
                style: AppText.label.copyWith(
                    color: AppColors.title, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          ClipRRect(
            borderRadius: AppRadius.fullAll,
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: AppColors.sunken,
              color: AppColors.brand600,
            ),
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            '${sub.jobsRemaining} job post${sub.jobsRemaining == 1 ? '' : 's'} remaining',
            style: AppText.caption,
          ),
        ],
      ),
    );
  }
}

// ── Features Card ────────────────────────────────────────────────────────────

class _FeaturesCard extends StatelessWidget {
  final List<String> features;
  const _FeaturesCard({required this.features});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Plan features', style: AppText.subtitle),
          const SizedBox(height: AppSpacing.s8),
          ...features.take(8).map((f) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.s8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 1),
                      child: Icon(Icons.check_circle_rounded,
                          size: 18, color: AppColors.success),
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    Expanded(
                      child: Text(f,
                          style: AppText.body.copyWith(color: AppColors.title)),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}

// ── No Subscription Card ──────────────────────────────────────────────────────

class _NoSubscriptionCard extends StatelessWidget {
  const _NoSubscriptionCard();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.s24),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: AppColors.brand50,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.workspace_premium_outlined,
                size: 32, color: AppColors.brand950),
          ),
          const SizedBox(height: AppSpacing.s16),
          Text('No active subscription',
              textAlign: TextAlign.center, style: AppText.title),
          const SizedBox(height: AppSpacing.s8),
          Text(
            'Upgrade your plan to unlock premium features.',
            textAlign: TextAlign.center,
            style: AppText.body,
          ),
          const SizedBox(height: AppSpacing.s16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => context.push(PlansView.routePath),
              child: const Text('Browse plans'),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Upgrade Banner Card ───────────────────────────────────────────────────────

class _UpgradeBannerCard extends StatelessWidget {
  final SubscriptionPlan nextPlan;
  const _UpgradeBannerCard({required this.nextPlan});

  @override
  Widget build(BuildContext context) {
    final priceLabel = nextPlan.finalPrice == 0
        ? 'Free'
        : '${taka(nextPlan.finalPrice)} /${_cycleShort(nextPlan.billingCycle)}';
    final previewFeatures = nextPlan.features.take(3).toList();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AppIconTile(Icons.arrow_circle_up_rounded),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Upgrade to ${nextPlan.name}',
                        style: AppText.subtitle),
                    Text(
                      priceLabel,
                      style: AppText.label.copyWith(
                        color: AppColors.brand700,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (previewFeatures.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s12),
            ...previewFeatures.map((f) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.s4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(Icons.check_circle_rounded,
                            size: 16, color: AppColors.success),
                      ),
                      const SizedBox(width: AppSpacing.s8),
                      Expanded(child: Text(f, style: AppText.label)),
                    ],
                  ),
                )),
          ],
          const SizedBox(height: AppSpacing.s12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => context.push(PlansView.routePath),
              child: const Text('Upgrade now'),
            ),
          ),
        ],
      ),
    );
  }

  static String _cycleShort(String cycle) => switch (cycle) {
        'monthly' => 'month',
        'yearly' => 'year',
        'quarterly' => 'quarter',
        _ => cycle,
      };
}

// ── Scheduled Downgrade Banner ────────────────────────────────────────────────

class _ScheduledDowngradeBanner extends StatelessWidget {
  final String targetName;
  final DateTime effectiveDate;
  final VoidCallback onCancel;
  const _ScheduledDowngradeBanner({
    required this.targetName,
    required this.effectiveDate,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16, AppSpacing.s12, AppSpacing.s4, AppSpacing.s12),
      decoration: const BoxDecoration(
        color: AppColors.warningSoft,
        borderRadius: AppRadius.mdAll,
      ),
      child: Row(
        children: [
          const Icon(Icons.schedule_rounded,
              size: 20, color: AppColors.warningText),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Downgrade to $targetName scheduled',
                  style: AppText.label.copyWith(
                      color: AppColors.title, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  'Takes effect ${_fmtDate(effectiveDate)}. You keep your current plan until then.',
                  style: AppText.caption.copyWith(color: AppColors.body),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.s4),
          TextButton(
            onPressed: onCancel,
            style:
                TextButton.styleFrom(foregroundColor: AppColors.warningText),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
}

// ── Credits Grid ──────────────────────────────────────────────────────────────

class _CreditsGrid extends StatelessWidget {
  final UserCreditsModel credits;
  const _CreditsGrid({required this.credits});

  @override
  Widget build(BuildContext context) {
    final items = [
      _CreditItem(
          'AI credits', credits.availableCredits, Icons.auto_awesome_outlined),
      _CreditItem('Match analysis', credits.skillGapAnalysis,
          Icons.analytics_outlined),
      _CreditItem('Interview prep', credits.interviewQuestionCredits,
          Icons.quiz_outlined),
      _CreditItem('External saves', credits.externalJobSaveCredits,
          Icons.bookmark_outline_rounded),
      _CreditItem(
          'Messages', credits.directMessageCredits, Icons.chat_bubble_outline_rounded),
      _CreditItem(
          credits.jobBoostCredits > 0 ? 'Job boosts' : 'Application boosts',
          credits.jobBoostCredits > 0
              ? credits.jobBoostCredits
              : credits.applicationBoostCredits,
          Icons.rocket_launch_outlined),
    ];

    final allZero = items.every((i) => i.count == 0);
    if (allZero) {
      return AppCard(
        child: Row(
          children: [
            const AppIconTile(Icons.lock_outline_rounded),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Text(
                'Upgrade your plan to unlock AI credits and premium features.',
                style: AppText.body,
              ),
            ),
          ],
        ),
      );
    }

    // Rows of two that size to their content — a fixed aspect-ratio grid
    // overflows with larger system font sizes.
    return Column(
      children: [
        for (var i = 0; i < items.length; i += 2)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : AppSpacing.s12),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _CreditCard(item: items[i])),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: i + 1 < items.length
                        ? _CreditCard(item: items[i + 1])
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _CreditItem {
  final String label;
  final int count;
  final IconData icon;
  const _CreditItem(this.label, this.count, this.icon);
}

class _CreditCard extends StatelessWidget {
  final _CreditItem item;
  const _CreditCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIconTile(item.icon, size: 32),
          const SizedBox(height: AppSpacing.s8),
          Text(
            // Backend sends -1 for unlimited.
            item.count < 0 ? 'Unlimited' : '${item.count}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.title,
          ),
          Text(
            item.label,
            style: AppText.caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

// ── Cancel Subscription Button ────────────────────────────────────────────────

class _CancelSubscriptionButton extends StatelessWidget {
  final VoidCallback onCancel;
  const _CancelSubscriptionButton({required this.onCancel});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton(
        onPressed: onCancel,
        style: TextButton.styleFrom(foregroundColor: AppColors.errorText),
        child: const Text('Cancel subscription'),
      ),
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────

/// Tiny uppercase eyebrow above a group (`micro`, the one place for caps).
class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: AppSpacing.s4, bottom: AppSpacing.s8),
      child: Text(
        text.toUpperCase(),
        style: AppText.micro.copyWith(letterSpacing: 0.6),
      ),
    );
  }
}

class _SubscriptionSkeleton extends StatelessWidget {
  const _SubscriptionSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.s16),
      children: const [
        SkeletonBox(height: 168, radius: AppRadius.lgAll),
        SizedBox(height: AppSpacing.s12),
        SkeletonBox(height: 96, radius: AppRadius.lgAll),
        SizedBox(height: AppSpacing.s24),
        SkeletonBox(width: 64, height: 10),
        SizedBox(height: AppSpacing.s8),
        Row(
          children: [
            Expanded(child: SkeletonBox(height: 96, radius: AppRadius.lgAll)),
            SizedBox(width: AppSpacing.s12),
            Expanded(child: SkeletonBox(height: 96, radius: AppRadius.lgAll)),
          ],
        ),
      ],
    );
  }
}

/// "8 Nov 2026".
String _fmtDate(DateTime dt) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
}
