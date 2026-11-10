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
import 'package:nidusjob_mobile/src/features/subscription/view/checkout_mixin.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/checkout_view.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';

class PlansView extends ConsumerStatefulWidget {
  static const routePath = '/settings/plans';

  const PlansView({super.key});

  @override
  ConsumerState<PlansView> createState() => _PlansViewState();
}

class _PlansViewState extends ConsumerState<PlansView> with SslCheckoutMixin {
  bool _isPricingTab = true;

  // 0 = monthly, 1 = quarterly, 2 = yearly
  int _billingIndex = 0;

  final _cycles = ['Monthly', 'Quarterly', 'Yearly'];
  final _cycleKeys = ['monthly', 'quarterly', 'yearly'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(plansProvider.notifier).refresh();
      ref.read(creditPackagesProvider.notifier).refresh();
      ref.read(perJobPlansProvider.notifier).refresh();
      // Needed so plan cards can mark the user's current plan.
      ref.read(subscriptionProvider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: const AppHeader(title: 'Plans & credits', showBell: false),
      // Everything scrolls together: a pinned offer + toggle took ~40% of
      // the screen with large system text.
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(0, AppSpacing.s16, 0,
            AppSpacing.s32 + MediaQuery.paddingOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Live promo offer — best spot to convert (banner hides itself
            // when there is none or the user closed it).
            const Padding(
              padding: AppSpacing.screen,
              child: OfferBanner(),
            ),
            _MainToggle(
              isPricing: _isPricingTab,
              onPricing: () => setState(() => _isPricingTab = true),
              onCredits: () => setState(() => _isPricingTab = false),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s16, AppSpacing.s16, AppSpacing.s16, 0),
              child: _isPricingTab
                  ? _buildPricingContent()
                  : _buildCreditsContent(),
            ),
          ],
        ),
      ),
    );
  }

  // Checkout engine (runCheckout / verify poll / snack) lives in SslCheckoutMixin.

  // ── Pricing Tab ──────────────────────────────────────────────────────────────

  Widget _buildPricingContent() {
    final async = ref.watch(plansProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _BillingCycleToggle(
          cycles: _cycles,
          selected: _billingIndex,
          onSelect: (i) => setState(() => _billingIndex = i),
        ),
        const SizedBox(height: AppSpacing.s16),
        async.when(
          loading: () => const _CardsSkeleton(height: 260),
          error: (err, _) => _RetryCard(
            message: err.toString(),
            onRetry: () => ref.read(plansProvider.notifier).refresh(),
          ),
          data: (plans) {
            final filtered = plans
                .where((p) => p.billingCycle == _cycleKeys[_billingIndex])
                .toList();
            final display = filtered.isEmpty ? plans : filtered;
            if (display.isEmpty) {
              return const _EmptyCard(message: 'No plans available right now.');
            }
            // Current plan id (null = free/no paid sub) so cards can mark it.
            final activePlanId = ref
                .watch(subscriptionProvider)
                .asData
                ?.value
                ?.subscription
                ?.plan
                .id;
            final popularIndex = display.indexWhere((p) => !p.isFree);
            return Column(
              children: List.generate(display.length, (i) {
                final plan = display[i];
                final isCurrent = activePlanId != null
                    ? plan.id == activePlanId
                    : plan.isFree;
                return Padding(
                  padding: EdgeInsets.only(
                      bottom: i < display.length - 1 ? AppSpacing.s12 : 0),
                  child: _PlanCard(
                    plan: plan,
                    isPopular: i == popularIndex && display.length > 1,
                    isCurrentPlan: isCurrent,
                    cycleLabel: _cycleLabel,
                    purchasing: checkoutBusy,
                    onBuy: () => _handleBuyPlan(plan),
                  ),
                );
              }),
            );
          },
        ),
        _buildPerJobPlansSection(),
      ],
    );
  }

  String get _cycleLabel {
    switch (_billingIndex) {
      case 1:
        return '/quarter';
      case 2:
        return '/year';
      default:
        return '/month';
    }
  }

  Future<void> _handleBuyPlan(SubscriptionPlan plan) async {
    if (plan.isFree) {
      context.showInfoSnackBar('You are already on the free plan.');
      return;
    }
    // Paid plans go through the dedicated checkout page (preview + coupon).
    await context.push(
      CheckoutView.routePath,
      extra: CheckoutArgs.subscription(plan),
    );
  }

  // ── Per-Job Plans section (appended to pricing tab) ──────────────────────────

  Widget _buildPerJobPlansSection() {
    final async = ref.watch(perJobPlansProvider);
    return async.when(
      loading: () => const SizedBox.shrink(),
      error: (e, _) => const SizedBox.shrink(),
      data: (plans) {
        if (plans.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: AppSpacing.s32),
            Text('Pay per job', style: AppText.title),
            const SizedBox(height: AppSpacing.s4),
            Text('One-time plans for individual job applications',
                style: AppText.caption),
            const SizedBox(height: AppSpacing.s12),
            ...plans.asMap().entries.map((e) {
              final plan = e.value;
              return Padding(
                padding: EdgeInsets.only(
                    bottom: e.key < plans.length - 1 ? AppSpacing.s12 : 0),
                child: _PerJobPlanCard(
                  plan: plan,
                  purchasing: checkoutBusy,
                  onBuy: () => _handleBuyPerJobPlan(plan),
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Future<void> _handleBuyPerJobPlan(PerJobPlan plan) async {
    // Per-job has no coupon/preview on web — keep the one-tap checkout.
    await runCheckout(
      () => checkoutRepo.purchasePerJobPlan(plan.id),
      successMsg: 'Per-job plan activated!',
    );
  }

  // ── Credits Tab ───────────────────────────────────────────────────────────────

  Widget _buildCreditsContent() {
    final async = ref.watch(creditPackagesProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Credit packages', style: AppText.title),
        const SizedBox(height: AppSpacing.s4),
        Text('Use credits for AI features and applications',
            style: AppText.caption),
        const SizedBox(height: AppSpacing.s16),
        async.when(
          loading: () => const _CardsSkeleton(height: 96),
          error: (err, _) => _RetryCard(
            message: err.toString(),
            onRetry: () => ref.read(creditPackagesProvider.notifier).refresh(),
          ),
          data: (packages) {
            if (packages.isEmpty) {
              return const _EmptyCard(
                  message: 'No credit packages available right now.');
            }
            final highlightIdx =
                packages.length > 1 ? packages.length ~/ 2 : 0;
            return Column(
              children: List.generate(packages.length, (i) {
                final pkg = packages[i];
                return Padding(
                  padding: EdgeInsets.only(
                      bottom: i < packages.length - 1 ? AppSpacing.s12 : 0),
                  child: _CreditPackageCard(
                    package: pkg,
                    isHighlighted: i == highlightIdx,
                    purchasing: checkoutBusy,
                    onBuy: () => _handleBuyCredits(pkg),
                  ),
                );
              }),
            );
          },
        ),
      ],
    );
  }

  Future<void> _handleBuyCredits(CreditPackage pkg) async {
    await context.push(
      CheckoutView.routePath,
      extra: CheckoutArgs.credits(pkg),
    );
  }
}

// ── Highlighted card shell ────────────────────────────────────────────────────

/// Card for a plan or credit package. The recommended one gets the single
/// allowed coloured edge: a `brand600` border.
class _OptionCard extends StatelessWidget {
  final bool highlighted;
  final Widget child;

  const _OptionCard({required this.highlighted, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(
          color: highlighted ? AppColors.brand600 : AppColors.border,
          width: highlighted ? 1.5 : 1,
        ),
        boxShadow: AppShadows.card,
      ),
      child: child,
    );
  }
}

// ── Plan Card ──────────────────────────────────────────────────────────────────

class _PlanCard extends StatelessWidget {
  final SubscriptionPlan plan;
  final bool isPopular;
  final bool isCurrentPlan;
  final String cycleLabel;
  final bool purchasing;
  final VoidCallback onBuy;

  const _PlanCard({
    required this.plan,
    required this.isPopular,
    required this.isCurrentPlan,
    required this.cycleLabel,
    required this.purchasing,
    required this.onBuy,
  });

  @override
  Widget build(BuildContext context) {
    final isFree = plan.isFree;
    // Current free plan / current paid plan → not a fresh purchase.
    // Free-current & paid-current: free is disabled ("Current plan"),
    // paid-current is tappable ("Renew plan").
    final isCurrentFree = isCurrentPlan && isFree;
    final canBuy = !isCurrentFree && !purchasing;
    final buttonLabel = isCurrentFree
        ? 'Current plan'
        : (isCurrentPlan ? 'Renew plan' : 'Get started');

    final busyIndicator = SizedBox(
      width: 18,
      height: 18,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        color: isFree ? AppColors.brand950 : AppColors.surface,
      ),
    );
    final label = purchasing && !isCurrentFree ? busyIndicator : Text(buttonLabel);

    return _OptionCard(
      highlighted: isPopular,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isPopular || isCurrentPlan) ...[
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: [
                if (isPopular)
                  const AppStatusChip(
                    label: 'Most popular',
                    tone: AppTone.brand,
                    icon: Icons.star_rounded,
                  ),
                if (isCurrentPlan)
                  const AppStatusChip(
                    label: 'Current plan',
                    tone: AppTone.success,
                    icon: Icons.check_circle_rounded,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.s12),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  plan.name.isNotEmpty ? plan.name : plan.tier,
                  style: AppText.title,
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              Text.rich(
                TextSpan(children: [
                  TextSpan(
                    text: isFree ? 'Free' : taka(plan.finalPrice),
                    style: AppText.headline,
                  ),
                  if (!isFree)
                    TextSpan(text: ' $cycleLabel', style: AppText.caption),
                ]),
              ),
            ],
          ),
          if (plan.description.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s4),
            Text(plan.description, style: AppText.label),
          ],
          if (plan.discountPercentage > 0) ...[
            const SizedBox(height: AppSpacing.s8),
            AppStatusChip(
              label: '${plan.discountPercentage.toStringAsFixed(0)}% off',
              tone: AppTone.brand,
            ),
          ],
          const SizedBox(height: AppSpacing.s16),
          ...plan.features.take(6).map((f) => _FeatureRow(text: f)),
          if (plan.aiCredits > 0)
            _FeatureRow(text: '${plan.aiCredits} AI credits included'),
          const SizedBox(height: AppSpacing.s8),
          SizedBox(
            width: double.infinity,
            child: isFree
                ? OutlinedButton(onPressed: canBuy ? onBuy : null, child: label)
                : FilledButton(onPressed: canBuy ? onBuy : null, child: label),
          ),
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final String text;
  const _FeatureRow({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(Icons.check_circle_rounded,
                color: AppColors.success, size: 18),
          ),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: Text(text,
                style: AppText.body.copyWith(color: AppColors.title)),
          ),
        ],
      ),
    );
  }
}

// ── Credit Package Card ────────────────────────────────────────────────────────

class _CreditPackageCard extends StatelessWidget {
  final CreditPackage package;
  final bool isHighlighted;
  final bool purchasing;
  final VoidCallback onBuy;

  const _CreditPackageCard({
    required this.package,
    required this.isHighlighted,
    required this.purchasing,
    required this.onBuy,
  });

  @override
  Widget build(BuildContext context) {
    return _OptionCard(
      highlighted: isHighlighted,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isHighlighted) ...[
            const AppStatusChip(
              label: 'Best value',
              tone: AppTone.brand,
              icon: Icons.star_rounded,
            ),
            const SizedBox(height: AppSpacing.s12),
          ],
          Row(
            children: [
              const AppIconTile(Icons.bolt_rounded),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${package.totalCredits} credits',
                        style: AppText.subtitle),
                    if (package.bonusCredits > 0)
                      Text(
                        '+${package.bonusCredits} bonus',
                        style: AppText.label.copyWith(
                          color: AppColors.successText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    Text('AI search, resume tools and more',
                        style: AppText.caption),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(taka(package.finalPrice), style: AppText.subtitle),
                  const SizedBox(height: AppSpacing.s4),
                  _CompactBuyButton(purchasing: purchasing, onBuy: onBuy),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Small primary "Buy" button for list rows (40px tall, 48px hit area).
class _CompactBuyButton extends StatelessWidget {
  final bool purchasing;
  final VoidCallback onBuy;
  const _CompactBuyButton({required this.purchasing, required this.onBuy});

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: purchasing ? null : onBuy,
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 40),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
      child: purchasing
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: AppColors.surface),
            )
          : const Text('Buy'),
    );
  }
}

// ── Shared UI Widgets ─────────────────────────────────────────────────────────

/// Pricing | Credits segmented control: `sunken` track, white thumb.
class _MainToggle extends StatelessWidget {
  final bool isPricing;
  final VoidCallback onPricing;
  final VoidCallback onCredits;

  const _MainToggle({
    required this.isPricing,
    required this.onPricing,
    required this.onCredits,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: AppSpacing.screen,
      child: Container(
        height: 44,
        padding: const EdgeInsets.all(AppSpacing.s4),
        decoration: const BoxDecoration(
          color: AppColors.sunken,
          borderRadius: AppRadius.fullAll,
        ),
        child: Row(
          children: [
            Expanded(
                child: _ToggleBtn(
                    label: 'Pricing', active: isPricing, onTap: onPricing)),
            Expanded(
                child: _ToggleBtn(
                    label: 'Credits', active: !isPricing, onTap: onCredits)),
          ],
        ),
      ),
    );
  }
}

class _ToggleBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _ToggleBtn(
      {required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: active,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.base,
          curve: AppMotion.enter,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? AppColors.surface : AppColors.sunken,
            borderRadius: AppRadius.fullAll,
            boxShadow: active ? AppShadows.card : null,
          ),
          child: Text(
            label,
            style: AppText.label.copyWith(
              color: active ? AppColors.brand950 : AppColors.muted,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _BillingCycleToggle extends StatelessWidget {
  final List<String> cycles;
  final int selected;
  final ValueChanged<int> onSelect;
  const _BillingCycleToggle(
      {required this.cycles,
      required this.selected,
      required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: AppSpacing.s8,
      runSpacing: AppSpacing.s8,
      children: List.generate(
        cycles.length,
        (i) => FilterPill(
          label: cycles[i],
          selected: selected == i,
          onTap: () => onSelect(i),
        ),
      ),
    );
  }
}

class _CardsSkeleton extends StatelessWidget {
  final double height;
  const _CardsSkeleton({required this.height});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        3,
        (i) => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.s12),
          child: SkeletonBox(height: height, radius: AppRadius.lgAll),
        ),
      ),
    );
  }
}

/// Inline error inside the scrolling tab (AppErrorState needs a bounded
/// height, so this is its card-sized cousin).
class _RetryCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _RetryCard({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.s24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AppIconTile(Icons.wifi_off_rounded,
              color: AppColors.errorText, background: AppColors.errorSoft),
          const SizedBox(height: AppSpacing.s12),
          Text("Couldn't load this", style: AppText.subtitle),
          const SizedBox(height: AppSpacing.s4),
          Text(message, textAlign: TextAlign.center, style: AppText.label),
          const SizedBox(height: AppSpacing.s8),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final String message;
  const _EmptyCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.s24),
      child: Center(child: Text(message, style: AppText.body)),
    );
  }
}

// ── Per-Job Plan Card ─────────────────────────────────────────────────────────

class _PerJobPlanCard extends StatelessWidget {
  final PerJobPlan plan;
  final bool purchasing;
  final VoidCallback onBuy;

  const _PerJobPlanCard({
    required this.plan,
    required this.purchasing,
    required this.onBuy,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(plan.name, style: AppText.subtitle),
                const SizedBox(height: 2),
                Text(
                  '${plan.jobLimit} job${plan.jobLimit == 1 ? '' : 's'} · ${plan.durationDays} days',
                  style: AppText.label.copyWith(color: AppColors.muted),
                ),
                if (plan.description.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.s4),
                  Text(
                    plan.description,
                    style: AppText.caption,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(taka(plan.finalPrice), style: AppText.subtitle),
              const SizedBox(height: AppSpacing.s4),
              _CompactBuyButton(purchasing: purchasing, onBuy: onBuy),
            ],
          ),
        ],
      ),
    );
  }
}
