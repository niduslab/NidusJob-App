import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/offers/view/offer_widgets.dart';
import 'package:nidusjob_mobile/src/features/subscription/model/subscription_model.dart';
import 'package:nidusjob_mobile/src/features/subscription/provider/subscription_provider.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/checkout_mixin.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/checkout_view.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';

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
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: const AppHeader(title: 'Plans & Credits', showBell: false),
      body: Column(
        children: [
          const SizedBox(height: 16),
          // Live promo offer — best spot to convert (banner hides itself
          // when there is none or the user closed it).
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: OfferBanner(),
          ),
          _MainToggle(
            isPricing: _isPricingTab,
            onPricing: () => setState(() => _isPricingTab = true),
            onCredits: () => setState(() => _isPricingTab = false),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
              child: _isPricingTab
                  ? _buildPricingContent()
                  : _buildCreditsContent(),
            ),
          ),
        ],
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
        const SizedBox(height: 20),
        async.when(
          loading: () => _PlansShimmer(),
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
              return const _EmptyCard(message: 'No plans available.');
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
                  padding:
                      EdgeInsets.only(bottom: i < display.length - 1 ? 16 : 0),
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
        return '/ quarter';
      case 2:
        return '/ year';
      default:
        return '/ month';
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
            const SizedBox(height: 32),
            const Text(
              'Pay Per Job',
              style: TextStyle(
                color: AppColors.black87,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'One-time plans for individual job applications',
              style: TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 16),
            ...plans.asMap().entries.map((e) {
              final plan = e.value;
              return Padding(
                padding: EdgeInsets.only(
                    bottom: e.key < plans.length - 1 ? 12 : 0),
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
        const Text(
          'Credit Packages',
          style: TextStyle(
            color: AppColors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Use credits for individual AI features & applications',
          style: TextStyle(color: AppColors.textMuted, fontSize: 13),
        ),
        const SizedBox(height: 20),
        async.when(
          loading: () => _CreditsShimmer(),
          error: (err, _) => _RetryCard(
            message: err.toString(),
            onRetry: () => ref.read(creditPackagesProvider.notifier).refresh(),
          ),
          data: (packages) {
            if (packages.isEmpty) {
              return const _EmptyCard(
                  message: 'No credit packages available.');
            }
            final highlightIdx =
                packages.length > 1 ? packages.length ~/ 2 : 0;
            return Column(
              children: List.generate(packages.length, (i) {
                final pkg = packages[i];
                return Padding(
                  padding: EdgeInsets.only(
                      bottom: i < packages.length - 1 ? 16 : 0),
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
    // Free-current & paid-current: free is disabled ("Current Plan"),
    // paid-current is tappable ("Renew Plan").
    final isCurrentFree = isCurrentPlan && isFree;
    final canBuy = !isCurrentFree && !purchasing;
    final buttonLabel = isCurrentFree
        ? 'Current Plan'
        : (isCurrentPlan ? 'Renew Plan' : 'Get Started');

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: EdgeInsets.fromLTRB(20, isPopular ? 28 : 20, 20, 20),
          decoration: BoxDecoration(
            color: isPopular ? AppColors.primaryDark : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: isPopular
                    ? AppColors.primaryDark
                    : AppColors.cardBorder),
            boxShadow: isPopular
                ? [
                    BoxShadow(
                      color: AppColors.primaryDark.withValues(alpha: 0.25),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    )
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    )
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    plan.name.isNotEmpty ? plan.name : plan.tier,
                    style: TextStyle(
                      color: isPopular ? Colors.white : Colors.black87,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        isFree
                            ? 'Free'
                            : '৳ ${plan.finalPrice.toStringAsFixed(0)}',
                        style: TextStyle(
                          color: isPopular ? Colors.white : Colors.black87,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (!isFree) ...[
                        const SizedBox(width: 2),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Text(
                            cycleLabel,
                            style: TextStyle(
                              color: isPopular
                                  ? Colors.white60
                                  : AppColors.textMuted,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
              if (plan.description.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  plan.description,
                  style: TextStyle(
                    color: isPopular
                        ? Colors.white.withValues(alpha: 0.7)
                        : AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
              if (plan.discountPercentage > 0) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${plan.discountPercentage.toStringAsFixed(0)}% OFF',
                    style: TextStyle(
                      color:
                          isPopular ? AppColors.accent : AppColors.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              ...plan.features.take(6).map((f) =>
                  _FeatureRow(text: f, isPopular: isPopular)),
              if (plan.aiCredits > 0)
                _FeatureRow(
                    text: '${plan.aiCredits} AI Credits included',
                    isPopular: isPopular),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 42,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isFree
                        ? (isPopular
                            ? Colors.white.withValues(alpha: 0.12)
                            : AppColors.grey100)
                        : (isPopular ? AppColors.primary : Colors.white),
                    foregroundColor: isFree
                        ? (isPopular ? Colors.white38 : AppColors.grey400)
                        : (isPopular ? Colors.white : AppColors.primaryDark),
                    side: BorderSide(
                      color: isFree
                          ? Colors.transparent
                          : (isPopular
                              ? Colors.transparent
                              : AppColors.primaryDark),
                    ),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    elevation: 0,
                  ),
                  onPressed: canBuy ? onBuy : null,
                  child: purchasing && !isCurrentFree
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: isPopular
                                ? Colors.white
                                : AppColors.primaryDark,
                          ),
                        )
                      : Text(
                          buttonLabel,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                ),
              ),
            ],
          ),
        ),
        if (isPopular)
          Positioned(
            top: -11,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Most Popular',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final String text;
  final bool isPopular;
  const _FeatureRow({required this.text, required this.isPopular});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle_rounded,
              color: AppColors.primary, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: isPopular ? Colors.white : Colors.black87,
                fontSize: 13,
              ),
            ),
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
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding:
              EdgeInsets.fromLTRB(20, isHighlighted ? 26 : 18, 20, 18),
          decoration: BoxDecoration(
            color: isHighlighted ? AppColors.primaryDark : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: isHighlighted
                    ? AppColors.primaryDark
                    : AppColors.cardBorder),
            boxShadow: isHighlighted
                ? [
                    BoxShadow(
                      color:
                          AppColors.primaryDark.withValues(alpha: 0.25),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    )
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    )
                  ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isHighlighted
                      ? Colors.white.withValues(alpha: 0.15)
                      : AppColors.accentLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.bolt_rounded,
                  color:
                      isHighlighted ? Colors.white : AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${package.totalCredits} Credits',
                      style: TextStyle(
                        color:
                            isHighlighted ? Colors.white : Colors.black87,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    if (package.bonusCredits > 0)
                      Text(
                        '+${package.bonusCredits} bonus',
                        style: TextStyle(
                          color: isHighlighted
                              ? AppColors.accent
                              : AppColors.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    Text(
                      'AI search, resume tools & more',
                      style: TextStyle(
                        color: isHighlighted
                            ? Colors.white60
                            : AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '৳ ${package.finalPrice.toStringAsFixed(0)}',
                    style: TextStyle(
                      color:
                          isHighlighted ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 32,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isHighlighted
                            ? AppColors.primary
                            : AppColors.primaryDark,
                        foregroundColor: Colors.white,
                        padding:
                            const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                        elevation: 0,
                      ),
                      onPressed: purchasing ? null : onBuy,
                      child: purchasing
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const Text('Buy',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (isHighlighted)
          Positioned(
            top: -11,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Best Value',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ── Shared UI Widgets ─────────────────────────────────────────────────────────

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
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Row(
          children: [
            Expanded(
                child: _ToggleBtn(
                    label: 'Pricing',
                    active: isPricing,
                    onTap: onPricing)),
            Expanded(
                child: _ToggleBtn(
                    label: 'Credits',
                    active: !isPricing,
                    onTap: onCredits)),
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
    return GestureDetector(
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? AppColors.primaryDark : Colors.transparent,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : AppColors.textMuted,
            fontWeight:
                active ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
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
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(cycles.length, (i) {
        final active = selected == i;
        return GestureDetector(
          onTap: () => onSelect(i),
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: active ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: active
                      ? AppColors.primary
                      : AppColors.cardBorder),
            ),
            child: Text(
              cycles[i],
              style: TextStyle(
                color: active
                    ? AppColors.primaryDark
                    : AppColors.textMuted,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _PlansShimmer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
          3,
          (i) => Container(
                margin: const EdgeInsets.only(bottom: 16),
                height: 180,
                decoration: BoxDecoration(
                  color: AppColors.grey200,
                  borderRadius: BorderRadius.circular(14),
                ),
              )),
    );
  }
}

class _CreditsShimmer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
          3,
          (i) => Container(
                margin: const EdgeInsets.only(bottom: 16),
                height: 80,
                decoration: BoxDecoration(
                  color: AppColors.grey200,
                  borderRadius: BorderRadius.circular(14),
                ),
              )),
    );
  }
}

class _RetryCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _RetryCard({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.wifi_off_rounded,
              size: 36, color: AppColors.grey400),
          const SizedBox(height: 12),
          Text(message,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 13, color: AppColors.black54)),
          const SizedBox(height: 12),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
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
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Center(
        child: Text(message,
            style:
                const TextStyle(fontSize: 14, color: AppColors.grey500)),
      ),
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
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.grey200, width: 1.5),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  plan.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${plan.jobLimit} job${plan.jobLimit == 1 ? '' : 's'} · ${plan.durationDays} days',
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.textMuted),
                ),
                if (plan.description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    plan.description,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textMuted),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '৳${plan.finalPrice.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 34,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryDark,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  onPressed: purchasing ? null : onBuy,
                  child: purchasing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Buy', style: TextStyle(fontSize: 13)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
