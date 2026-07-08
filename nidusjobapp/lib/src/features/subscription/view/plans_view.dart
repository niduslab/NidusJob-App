import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/rc_config.dart';
import 'package:nidusjob_mobile/src/features/subscription/model/subscription_model.dart';
import 'package:nidusjob_mobile/src/features/subscription/provider/subscription_provider.dart';
import 'package:nidusjob_mobile/src/features/subscription/repository/subscription_repository.dart';
import 'package:nidusjob_mobile/src/features/subscription/service/revenuecat_service.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

class PlansView extends ConsumerStatefulWidget {
  static const routePath = '/settings/plans';

  const PlansView({super.key});

  @override
  ConsumerState<PlansView> createState() => _PlansViewState();
}

class _PlansViewState extends ConsumerState<PlansView> {
  bool _isPricingTab = true;

  // 0 = monthly, 1 = quarterly, 2 = yearly
  int _billingIndex = 0;

  final _cycles = ['Monthly', 'Quarterly', 'Yearly'];
  final _cycleKeys = ['monthly', 'quarterly', 'yearly'];

  Map<String, Package> _rcPackages = {};
  bool _rcLoading = true;

  bool _purchasing = false;
  bool _restoring = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(plansProvider.notifier).refresh();
      ref.read(creditPackagesProvider.notifier).refresh();
      ref.read(perJobPlansProvider.notifier).refresh();
      _loadRcOffering();
    });
  }

  Future<void> _loadRcOffering() async {
    final offering = await RevenueCatService.fetchJobSeekerOffering();
    if (!mounted) return;
    setState(() {
      _rcPackages = offering != null
          ? RevenueCatService.packageMap(offering)
          : {};
      _rcLoading = false;
    });
  }

  // Looks up the RC Package matching a backend plan by product ID convention.
  Package? _packageFor(SubscriptionPlan plan) =>
      _rcPackages[RCConfig.productId(plan.tier, plan.billingCycle)];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: const AppHeader(title: 'Plans & Credits', showBell: false),
      body: Column(
        children: [
          const SizedBox(height: 16),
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
          // Restore purchases (required by Apple App Store guidelines)
          _RestoreButton(
            loading: _restoring,
            onRestore: _handleRestore,
          ),
        ],
      ),
    );
  }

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
            final display =
                filtered.isEmpty ? plans : filtered;
            if (display.isEmpty) {
              return const _EmptyCard(message: 'No plans available.');
            }
            final popularIndex =
                display.indexWhere((p) => !p.isFree);
            return Column(
              children: List.generate(display.length, (i) {
                final plan = display[i];
                final rcPkg = _packageFor(plan);
                return Padding(
                  padding:
                      EdgeInsets.only(bottom: i < display.length - 1 ? 16 : 0),
                  child: _PlanCard(
                    plan: plan,
                    isPopular: i == popularIndex && display.length > 1,
                    cycleLabel: _cycleLabel,
                    rcPackage: rcPkg,
                    rcLoading: _rcLoading,
                    purchasing: _purchasing,
                    onBuy: () => _handleBuyPlan(plan, rcPkg),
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

  Future<void> _handleBuyPlan(SubscriptionPlan plan, Package? rcPkg) async {
    if (plan.isFree) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You are already on the free plan.')),
      );
      return;
    }

    if (rcPkg == null) {
      // RC not yet configured for this product — offer no action
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Purchase not available yet. Please try again later or visit our website.',
          ),
        ),
      );
      return;
    }

    setState(() => _purchasing = true);
    try {
      await RevenueCatService.purchase(rcPkg);
      if (!mounted) return;
      // Refresh backend subscription state — the RC webhook will have updated
      // the Django subscription by the time the user is back on this screen.
      ref.read(subscriptionProvider.notifier).refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Purchase successful! Activating your plan…'),
          backgroundColor: AppColors.primary,
        ),
      );
    } on PlatformException catch (e) {
      if (!mounted) return;
      // User tapped cancel — no error message needed
      if (PurchasesErrorHelper.getErrorCode(e) ==
          PurchasesErrorCode.purchaseCancelledError) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'Purchase failed.')),
      );
    } finally {
      if (mounted) setState(() => _purchasing = false);
    }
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
                  purchasing: _purchasing,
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
    setState(() => _purchasing = true);
    final err = await ref.read(perJobPlansProvider.notifier).purchase(plan.id);
    if (!mounted) {
      setState(() => _purchasing = false);
      return;
    }
    setState(() => _purchasing = false);
    if (err != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(err)));
    } else {
      ref.read(subscriptionProvider.notifier).refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Per-job plan activated!'),
          backgroundColor: AppColors.primary,
        ),
      );
    }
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
            onRetry: () =>
                ref.read(creditPackagesProvider.notifier).refresh(),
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
                final rcProdId =
                    RCConfig.creditProductId(pkg.totalCredits);
                final rcPkg = _rcPackages[rcProdId];
                return Padding(
                  padding: EdgeInsets.only(
                      bottom: i < packages.length - 1 ? 16 : 0),
                  child: _CreditPackageCard(
                    package: pkg,
                    isHighlighted: i == highlightIdx,
                    purchasing: _purchasing,
                    onBuy: () => _handleBuyCredits(pkg, rcPkg),
                  ),
                );
              }),
            );
          },
        ),
      ],
    );
  }

  Future<void> _handleBuyCredits(CreditPackage pkg, Package? rcPkg) async {
    if (rcPkg == null) {
      // RC not yet configured; fall back to backend purchase
      await _handleBuyCreditsBackend(pkg);
      return;
    }

    setState(() => _purchasing = true);
    try {
      await RevenueCatService.purchase(rcPkg);
      if (!mounted) return;
      ref.read(subscriptionProvider.notifier).refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Credits purchased successfully!'),
          backgroundColor: AppColors.primary,
        ),
      );
    } on PlatformException catch (e) {
      if (!mounted) return;
      if (PurchasesErrorHelper.getErrorCode(e) ==
          PurchasesErrorCode.purchaseCancelledError) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'Purchase failed.')),
      );
    } finally {
      if (mounted) setState(() => _purchasing = false);
    }
  }

  Future<void> _handleBuyCreditsBackend(CreditPackage pkg) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Purchase Credits'),
        content: Text(
            'Buy ${pkg.totalCredits} credits for ৳ ${pkg.finalPrice.toStringAsFixed(0)}?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryDark,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final repo = SubscriptionRepository(dio: ref.read(dioProvider));
    final result = await repo.purchaseCredits(pkg.id);
    if (!mounted) return;
    result.fold(
      (f) => ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(f.message))),
      (_) {
        ref.read(subscriptionProvider.notifier).refresh();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Credits purchased successfully!')),
        );
      },
    );
  }

  // ── Restore Purchases ─────────────────────────────────────────────────────────

  Future<void> _handleRestore() async {
    setState(() => _restoring = true);
    try {
      final info = await RevenueCatService.restorePurchases();
      if (!mounted) return;
      final hasPremium = RevenueCatService.hasJobSeekerPremium(info);
      ref.read(subscriptionProvider.notifier).refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            hasPremium
                ? 'Purchases restored! Your plan is active.'
                : 'No previous purchases found.',
          ),
          backgroundColor: hasPremium ? AppColors.primary : null,
        ),
      );
    } on PlatformException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'Restore failed.')),
      );
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }
}

// ── Plan Card ──────────────────────────────────────────────────────────────────

class _PlanCard extends StatelessWidget {
  final SubscriptionPlan plan;
  final bool isPopular;
  final String cycleLabel;
  final Package? rcPackage;
  final bool rcLoading;
  final bool purchasing;
  final VoidCallback onBuy;

  const _PlanCard({
    required this.plan,
    required this.isPopular,
    required this.cycleLabel,
    required this.rcPackage,
    required this.rcLoading,
    required this.purchasing,
    required this.onBuy,
  });

  @override
  Widget build(BuildContext context) {
    final isFree = plan.isFree;
    // Button is disabled while a purchase is in flight or RC is loading
    final canBuy = !isFree && !purchasing && !rcLoading;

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
                  child: purchasing && !isFree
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
                          isFree
                              ? 'Current Plan'
                              : rcPackage == null && !rcLoading
                                  ? 'Coming Soon'
                                  : 'Get Started',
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

// ── Restore Button ────────────────────────────────────────────────────────────

class _RestoreButton extends StatelessWidget {
  final bool loading;
  final VoidCallback onRestore;
  const _RestoreButton({required this.loading, required this.onRestore});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.restore_rounded,
                size: 14, color: AppColors.grey400),
            const SizedBox(width: 6),
            GestureDetector(
              onTap: loading ? null : onRestore,
              child: loading
                  ? const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                          strokeWidth: 1.5, color: AppColors.grey400),
                    )
                  : Text(
                      'Restore Purchases',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.grey500,
                        decoration: TextDecoration.underline,
                        decorationColor: AppColors.grey400,
                      ),
                    ),
            ),
          ],
        ),
      ),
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
