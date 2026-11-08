import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/subscription/model/subscription_model.dart';
import 'package:nidusjob_mobile/src/features/subscription/provider/subscription_provider.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/plans_view.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';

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

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: const AppHeader(title: 'My Subscription', showBell: false),
      body: async.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (err, _) => _ErrorBody(
          message: err.toString(),
          onRetry: () => ref.read(subscriptionProvider.notifier).refresh(),
        ),
        data: (model) {
          if (model == null) {
            return _ErrorBody(
              message: 'Could not load subscription data.',
              onRetry: () => ref.read(subscriptionProvider.notifier).refresh(),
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
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, 80 + MediaQuery.viewPaddingOf(context).bottom),
      children: [
        // ── Plan Card ────────────────────────────────────────────────────
        if (sub != null) ...[
          _PlanCard(sub: sub),
          if (sub.scheduledPlan != null) ...[
            const SizedBox(height: 12),
            _ScheduledDowngradeBanner(
              targetName: sub.scheduledPlan!.tierDisplay.isNotEmpty
                  ? sub.scheduledPlan!.tierDisplay
                  : sub.scheduledPlan!.tier,
              effectiveDate: sub.endDate,
              onCancel: _cancelScheduledDowngrade,
            ),
          ],
          if (sub.isActive && !sub.isInGracePeriod) ...[
            const SizedBox(height: 8),
            _CancelSubscriptionButton(
              onCancel: () => _confirmCancel(context),
            ),
          ],
          const SizedBox(height: 12),
          _UsageCard(sub: sub),
          if (sub.plan.features.isNotEmpty) ...[
            const SizedBox(height: 12),
            _FeaturesCard(features: sub.plan.features),
          ],
          if (nextPlan != null) ...[
            const SizedBox(height: 12),
            _UpgradeBannerCard(nextPlan: nextPlan),
          ],
          const SizedBox(height: 20),
        ] else ...[
          _NoSubscriptionCard(),
          const SizedBox(height: 20),
        ],

        // ── Credits ──────────────────────────────────────────────────────
        _SectionLabel('Credits'),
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Subscription'),
        content: const Text(
            'Are you sure you want to cancel your subscription? You will lose access to premium features at the end of the billing period.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep Subscription'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Cancel Subscription',
                style: TextStyle(color: Colors.red)),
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

class _PlanCard extends StatelessWidget {
  final ActiveSubscriptionModel sub;
  const _PlanCard({required this.sub});

  @override
  Widget build(BuildContext context) {
    final isGrace = sub.isInGracePeriod;
    final statusColor = sub.isActive && !isGrace
        ? AppColors.primary
        : isGrace
            ? Colors.orange
            : AppColors.error;
    final statusBg = sub.isActive && !isGrace
        ? AppColors.background
        : isGrace
            ? const Color(0xFFFFF3E0)
            : AppColors.errorSurface;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primaryDark, AppColors.primaryDark.withValues(alpha: 0.85)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sub.plan.tierDisplay,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sub.plan.billingCycleDisplay,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isGrace ? 'Grace Period' : sub.statusDisplay,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _PlanStat(
                  label: 'Expires',
                  value: _fmtDate(sub.endDate)),
              const SizedBox(width: 24),
              _PlanStat(
                  label: 'Days Left',
                  value: '${sub.remainingDays}'),
              const SizedBox(width: 24),
              _PlanStat(
                  label: 'Amount Paid',
                  value: (double.tryParse(sub.amountPaid) ?? 0) == 0
                      ? 'Free'
                      : '৳${sub.amountPaid}'),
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
            style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6), fontSize: 11)),
        const SizedBox(height: 2),
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600)),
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

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Job Posts',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.black87)),
              Text(
                '$used / ${sub.plan.jobLimit}',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.grey600),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: AppColors.grey100,
              valueColor:
                  const AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${sub.jobsRemaining} job post${sub.jobsRemaining == 1 ? '' : 's'} remaining',
            style:
                TextStyle(fontSize: 12, color: AppColors.grey500),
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Plan Features',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.black87,
            ),
          ),
          const SizedBox(height: 10),
          ...features.take(8).map((f) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.check_circle_outline,
                        size: 15, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(f,
                          style: TextStyle(
                              fontSize: 13, color: AppColors.grey600)),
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
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          Icon(Icons.workspace_premium_outlined,
              size: 48, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          const Text(
            'No Active Subscription',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.black87),
          ),
          const SizedBox(height: 6),
          Text(
            'Upgrade your plan to unlock premium features.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.grey500),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => context.push(PlansView.routePath),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              child: const Text(
                'Browse Plans',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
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
        : '\$${nextPlan.finalPrice.toStringAsFixed(0)} / ${_cycleShort(nextPlan.billingCycle)}';
    final previewFeatures = nextPlan.features.take(3).toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.35), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(Icons.arrow_circle_up_rounded,
                    size: 19, color: AppColors.primary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Upgrade to ${nextPlan.name}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.black87,
                      ),
                    ),
                    Text(
                      priceLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (previewFeatures.isNotEmpty) ...[
            const SizedBox(height: 12),
            ...previewFeatures.map((f) => Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.check_circle_rounded,
                          size: 14, color: AppColors.primary),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(f,
                            style: TextStyle(
                                fontSize: 12, color: AppColors.grey600)),
                      ),
                    ],
                  ),
                )),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => context.push(PlansView.routePath),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              child: const Text(
                'Upgrade Now',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _cycleShort(String cycle) => switch (cycle) {
        'monthly' => 'mo',
        'yearly' => 'yr',
        'quarterly' => 'qtr',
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(Icons.schedule_rounded,
              size: 22, color: Colors.orange.shade800),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Downgrade to $targetName scheduled',
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.black87),
                ),
                const SizedBox(height: 2),
                Text(
                  'Takes effect ${_fmtDate(effectiveDate)}. You keep your current plan until then.',
                  style: TextStyle(fontSize: 12, color: AppColors.grey600),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onCancel,
            style: TextButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
            child: Text('Cancel',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.orange.shade900)),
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
          'AI Credits', credits.availableCredits, Icons.auto_awesome_outlined),
      _CreditItem('Match Analysis', credits.skillGapAnalysis,
          Icons.analytics_outlined),
      _CreditItem('Interview Prep', credits.interviewQuestionCredits,
          Icons.quiz_outlined),
      _CreditItem('External Saves', credits.externalJobSaveCredits,
          Icons.bookmark_outlined),
      _CreditItem(
          'Messages', credits.directMessageCredits, Icons.chat_outlined),
      _CreditItem(
          credits.jobBoostCredits > 0 ? 'Job Boosts' : 'App Boosts',
          credits.jobBoostCredits > 0
              ? credits.jobBoostCredits
              : credits.applicationBoostCredits,
          Icons.rocket_launch_outlined),
    ];

    final allZero = items.every((i) => i.count == 0);
    if (allZero) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Row(
          children: [
            Icon(Icons.lock_outline_rounded,
                size: 20, color: AppColors.grey400),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Upgrade your plan to unlock AI credits and premium features.',
                style: TextStyle(fontSize: 13, color: AppColors.grey500),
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
            padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _CreditCard(item: items[i])),
                  const SizedBox(width: 10),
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
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(item.icon, size: 15, color: AppColors.primary),
          ),
          const SizedBox(height: 8),
          Text(
            // Backend sends -1 for unlimited.
            item.count < 0 ? 'Unlimited' : '${item.count}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.black87,
            ),
          ),
          Text(
            item.label,
            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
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
        child: Text(
          'Cancel Subscription',
          style: TextStyle(
            fontSize: 13,
            color: AppColors.error,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.grey500,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _ErrorBody extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorBody({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded,
                size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 14, color: Colors.black54),
            ),
            const SizedBox(height: 16),
            TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

String _fmtDate(DateTime dt) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
}
