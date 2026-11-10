import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/offers/view/offer_widgets.dart';
import 'package:nidusjob_mobile/src/features/subscription/model/subscription_model.dart';
import 'package:nidusjob_mobile/src/features/subscription/provider/subscription_provider.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/checkout_mixin.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';

enum CheckoutMode { subscription, credits }

/// Typed args passed to [CheckoutView] via GoRouter `extra:`.
class CheckoutArgs {
  final CheckoutMode mode;
  final SubscriptionPlan? plan; // subscription mode
  final CreditPackage? package; // credits mode
  /// Pre-applied discount from a claimed promo offer (web `autoCoupon`).
  final CouponResult? autoCoupon;

  const CheckoutArgs.subscription(SubscriptionPlan this.plan,
      {this.autoCoupon})
      : mode = CheckoutMode.subscription,
        package = null;

  const CheckoutArgs.credits(CreditPackage this.package)
      : mode = CheckoutMode.credits,
        plan = null,
        autoCoupon = null;
}

/// Dedicated checkout page (Android prefers a page over a modal). Handles the
/// subscription and credit purchase flows: optional upgrade-preview, coupon,
/// terms, then the shared SDK checkout (or a scheduled downgrade).
class CheckoutView extends ConsumerStatefulWidget {
  static const routePath = '/settings/checkout';

  final CheckoutArgs args;
  const CheckoutView({super.key, required this.args});

  @override
  ConsumerState<CheckoutView> createState() => _CheckoutViewState();
}

class _CheckoutViewState extends ConsumerState<CheckoutView>
    with SslCheckoutMixin {
  final _couponCtrl = TextEditingController();

  // Subscription-only upgrade preview.
  UpgradePreviewResult? _preview;
  bool _previewLoading = false;
  String? _previewError;

  CouponResult? _coupon;
  bool _applyingCoupon = false;
  String? _couponError;

  bool _agreedTerms = false;
  bool _scheduling = false;

  CheckoutArgs get _args => widget.args;
  SubscriptionPlan get _plan => _args.plan!;
  CreditPackage get _pkg => _args.package!;

  @override
  void initState() {
    super.initState();
    final auto = _args.autoCoupon;
    if (auto != null) {
      _coupon = auto;
      _couponCtrl.text = auto.couponCode;
    }
    if (_args.mode == CheckoutMode.subscription) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadPreview());
    }
  }

  @override
  void dispose() {
    _couponCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPreview() async {
    setState(() {
      _previewLoading = true;
      _previewError = null;
    });
    final result = await checkoutRepo.previewUpgrade(_plan.id);
    if (!mounted) return;
    result.fold(
      (f) => setState(() {
        _previewError = f.message;
        _previewLoading = false;
      }),
      (p) => setState(() {
        _preview = p;
        _previewLoading = false;
      }),
    );
  }

  bool get _isDowngrade =>
      _preview?.action == PreviewAction.downgrade;

  // Price the user pays: coupon > preview.amountToPay > list price.
  double get _payable {
    if (_coupon != null) return _coupon!.finalPrice;
    if (_args.mode == CheckoutMode.subscription) {
      return _preview?.amountToPay ?? _plan.finalPrice;
    }
    return _pkg.finalPrice;
  }

  double get _listPrice => _args.mode == CheckoutMode.subscription
      ? _plan.finalPrice
      : _pkg.finalPrice;

  Future<void> _applyCoupon() async {
    final code = _couponCtrl.text.trim();
    if (code.isEmpty || _applyingCoupon) return;
    setState(() {
      _applyingCoupon = true;
      _couponError = null;
    });
    final planId = _args.mode == CheckoutMode.subscription ? _plan.id : _pkg.id;
    final planType = _args.mode == CheckoutMode.subscription
        ? 'subscription'
        : 'credit_package';
    final result =
        await checkoutRepo.applyCoupon(code, planId, planType: planType);
    if (!mounted) return;
    result.fold(
      (f) => setState(() {
        _couponError = f.message;
        _applyingCoupon = false;
      }),
      (c) => setState(() {
        _coupon = c;
        _applyingCoupon = false;
      }),
    );
  }

  void _removeCoupon() {
    setState(() {
      _coupon = null;
      _couponCtrl.clear();
      _couponError = null;
    });
  }

  Future<void> _onConfirm() async {
    if (_isDowngrade) {
      await _scheduleDowngrade();
      return;
    }
    final ok = _args.mode == CheckoutMode.subscription
        ? await runCheckout(
            () => checkoutRepo.initiatePayment(_plan.id,
                discountId: _coupon?.discountId),
            successMsg: 'Plan activated!',
          )
        : await runCheckout(
            () => checkoutRepo.purchaseCredits(_pkg.id,
                discountId: _coupon?.discountId),
            successMsg: 'Credits purchased successfully!',
          );
    if (ok && mounted) Navigator.of(context).pop(true);
  }

  Future<void> _scheduleDowngrade() async {
    if (_scheduling) return;
    setState(() => _scheduling = true);
    final result = await checkoutRepo.scheduleDowngrade(_plan.id);
    if (!mounted) return;
    setState(() => _scheduling = false);
    result.fold(
      (f) => checkoutSnack(f.message),
      (d) async {
        ref.read(subscriptionProvider.notifier).refresh();
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Downgrade scheduled'),
            content: Text(d.effectiveDate != null
                ? '${d.message}\n\nEffective ${_fmtDate(d.effectiveDate!)}.'
                : d.message),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        );
        if (mounted) Navigator.of(context).pop(true);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = checkoutBusy || _scheduling;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: const AppHeader(title: 'Checkout', showBell: false),
      body: _args.mode == CheckoutMode.subscription && _previewLoading
          ? const _CheckoutSkeleton()
          : SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(AppSpacing.s16,
                          AppSpacing.s16, AppSpacing.s16, AppSpacing.s24),
                      children: [
                        if (_previewError != null) ...[
                          _PreviewErrorCard(
                              message: _previewError!, onRetry: _loadPreview),
                          const SizedBox(height: AppSpacing.s12),
                        ],
                        _summaryCard(),
                        if (!_isDowngrade) ...[
                          const SizedBox(height: AppSpacing.s12),
                          _couponCard(),
                        ],
                        const SizedBox(height: AppSpacing.s12),
                        _priceCard(),
                        if (!_isDowngrade) ...[
                          const SizedBox(height: AppSpacing.s8),
                          _termsRow(),
                        ],
                      ],
                    ),
                  ),
                  _bottomBar(busy),
                ],
              ),
            ),
    );
  }

  // ── Summary ──────────────────────────────────────────────────────────────
  Widget _summaryCard() {
    final String title;
    final String subtitle;
    if (_args.mode == CheckoutMode.subscription) {
      title = _plan.name.isNotEmpty ? _plan.name : _plan.tier;
      subtitle = _preview?.message.isNotEmpty == true
          ? _preview!.message
          : _plan.description;
    } else {
      title = '${_pkg.totalCredits} credits';
      subtitle = _pkg.bonusCredits > 0
          ? '${_pkg.credits} + ${_pkg.bonusCredits} bonus credits'
          : 'One-time credit package';
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIconTile(
                _args.mode == CheckoutMode.subscription
                    ? Icons.workspace_premium_outlined
                    : Icons.auto_awesome_outlined,
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppText.subtitle),
                    if (_isDowngrade)
                      const Padding(
                        padding: EdgeInsets.only(top: AppSpacing.s4),
                        child: AppStatusChip(
                          label: 'Downgrade',
                          tone: AppTone.warning,
                          icon: Icons.trending_down_rounded,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s12),
            Text(subtitle, style: AppText.body),
          ],
        ],
      ),
    );
  }

  // ── Coupon ─────────────────────────────────────────────────────────────────
  Widget _couponCard() {
    final applied = _coupon != null;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Have a coupon?', style: AppText.subtitle),
          const SizedBox(height: AppSpacing.s12),
          if (applied)
            Row(
              children: [
                const Icon(Icons.check_circle_rounded,
                    size: 20, color: AppColors.success),
                const SizedBox(width: AppSpacing.s8),
                Expanded(
                  child: Text(
                    '${_coupon!.couponCode.isNotEmpty ? _coupon!.couponCode : 'Coupon'} applied'
                    '${_coupon!.discountAmount > 0 ? ' — you save ${taka(_coupon!.discountAmount)}' : ''}',
                    style: AppText.label.copyWith(
                      color: AppColors.successText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                    onPressed: _removeCoupon, child: const Text('Remove')),
              ],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: _couponCtrl,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _applyCoupon(),
                    decoration: InputDecoration(
                      hintText: 'Enter code',
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s12, vertical: 14),
                      errorText: _couponError,
                      errorMaxLines: 2,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s8),
                OutlinedButton(
                  onPressed: _applyingCoupon ? null : _applyCoupon,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(80, 48),
                    padding:
                        const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
                  ),
                  child: _applyingCoupon
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: AppColors.brand950))
                      : const Text('Apply'),
                ),
              ],
            ),
        ],
      ),
    );
  }

  // ── Price breakdown ──────────────────────────────────────────────────────
  Widget _priceCard() {
    final proration = _preview?.prorationCredit ?? 0;
    return AppCard(
      child: Column(
        children: [
          _priceRow('Price', taka(_listPrice)),
          if (_coupon != null && _coupon!.discountAmount > 0) ...[
            const SizedBox(height: AppSpacing.s8),
            _priceRow('Coupon discount', '− ${taka(_coupon!.discountAmount)}',
                saving: true),
          ],
          if (proration > 0) ...[
            const SizedBox(height: AppSpacing.s8),
            _priceRow('Proration credit', '− ${taka(proration)}',
                saving: true),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.s12),
            child: Divider(height: 1),
          ),
          _priceRow(
            _isDowngrade ? 'Due now' : 'Total',
            _isDowngrade ? taka(0) : taka(_payable),
            total: true,
          ),
          if (_isDowngrade && _preview?.currentEndDate != null) ...[
            const SizedBox(height: AppSpacing.s8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Takes effect ${_fmtDate(_preview!.currentEndDate!)} (end of current period). No refund.',
                style: AppText.caption,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _priceRow(String label, String value,
      {bool total = false, bool saving = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: total ? AppText.subtitle : AppText.label),
        Text(
          value,
          style: total
              ? AppText.title
              : AppText.label.copyWith(
                  color: saving ? AppColors.successText : AppColors.title,
                  fontWeight: FontWeight.w600,
                ),
        ),
      ],
    );
  }

  // ── Terms ──────────────────────────────────────────────────────────────────
  Widget _termsRow() {
    return InkWell(
      borderRadius: AppRadius.mdAll,
      onTap: () => setState(() => _agreedTerms = !_agreedTerms),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            value: _agreedTerms,
            onChanged: (v) => setState(() => _agreedTerms = v ?? false),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 14, right: AppSpacing.s8),
              child: Text(
                'I agree to the Terms of Service, Privacy Policy and Refund Policy.',
                style: AppText.caption.copyWith(color: AppColors.body),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Bottom bar ─────────────────────────────────────────────────────────────
  Widget _bottomBar(bool busy) {
    final canPay = _isDowngrade || _agreedTerms;
    final label = _isDowngrade
        ? 'Schedule downgrade'
        : _payable <= 0
            ? 'Confirm'
            : 'Pay ${taka(_payable)}';
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.s16, AppSpacing.s12, AppSpacing.s16, AppSpacing.s16),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: (busy || !canPay) ? null : _onConfirm,
            child: busy
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5, color: AppColors.surface))
                : Text(label),
          ),
        ),
      ),
    );
  }
}

class _PreviewErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _PreviewErrorCard({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s12, AppSpacing.s8, AppSpacing.s4, AppSpacing.s8),
      decoration: const BoxDecoration(
        color: AppColors.errorSoft,
        borderRadius: AppRadius.mdAll,
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              size: 20, color: AppColors.errorText),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: Text(
              "Couldn't load the price preview. $message",
              style: AppText.caption.copyWith(color: AppColors.errorText),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(foregroundColor: AppColors.errorText),
            child: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}

class _CheckoutSkeleton extends StatelessWidget {
  const _CheckoutSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.s16),
      children: const [
        SkeletonBox(height: 120, radius: AppRadius.lgAll),
        SizedBox(height: AppSpacing.s12),
        SkeletonBox(height: 104, radius: AppRadius.lgAll),
        SizedBox(height: AppSpacing.s12),
        SkeletonBox(height: 120, radius: AppRadius.lgAll),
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
