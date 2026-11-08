import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/subscription/model/subscription_model.dart';
import 'package:nidusjob_mobile/src/features/subscription/provider/subscription_provider.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/checkout_mixin.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';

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
            title: const Text('Downgrade Scheduled'),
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
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: const AppHeader(title: 'Checkout', showBell: false),
      body: _args.mode == CheckoutMode.subscription && _previewLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                      children: [
                        if (_previewError != null) ...[
                          _PreviewErrorCard(
                              message: _previewError!, onRetry: _loadPreview),
                          const SizedBox(height: 12),
                        ],
                        _summaryCard(),
                        if (!_isDowngrade) ...[
                          const SizedBox(height: 12),
                          _couponCard(),
                        ],
                        const SizedBox(height: 12),
                        _priceCard(),
                        if (!_isDowngrade) ...[
                          const SizedBox(height: 12),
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
      title = '${_pkg.totalCredits} Credits';
      subtitle = _pkg.bonusCredits > 0
          ? '${_pkg.credits} + ${_pkg.bonusCredits} bonus credits'
          : 'One-time credit package';
    }

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _args.mode == CheckoutMode.subscription
                      ? Icons.workspace_premium_outlined
                      : Icons.auto_awesome_outlined,
                  size: 20,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.black87)),
                    if (_isDowngrade)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: _badge('Downgrade', Colors.orange),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(subtitle,
                style: TextStyle(fontSize: 13, color: AppColors.grey600)),
          ],
        ],
      ),
    );
  }

  // ── Coupon ─────────────────────────────────────────────────────────────────
  Widget _couponCard() {
    final applied = _coupon != null;
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Have a coupon?',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.black87)),
          const SizedBox(height: 10),
          if (applied)
            Row(
              children: [
                const Icon(Icons.check_circle,
                    size: 18, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Applied${_coupon!.discountAmount > 0 ? ' — you save ৳${_coupon!.discountAmount.toStringAsFixed(0)}' : ''}',
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary),
                  ),
                ),
                TextButton(
                    onPressed: _removeCoupon, child: const Text('Remove')),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _couponCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      hintText: 'Enter code',
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                      errorText: _couponError,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _applyingCoupon ? null : _applyCoupon,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryDark,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                  ),
                  child: _applyingCoupon
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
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
    return _card(
      child: Column(
        children: [
          _priceRow('Price', '৳${_listPrice.toStringAsFixed(0)}'),
          if (_coupon != null && _coupon!.discountAmount > 0) ...[
            const SizedBox(height: 8),
            _priceRow('Coupon discount',
                '- ৳${_coupon!.discountAmount.toStringAsFixed(0)}',
                valueColor: AppColors.primary),
          ],
          if (proration > 0) ...[
            const SizedBox(height: 8),
            _priceRow(
                'Proration credit', '- ৳${proration.toStringAsFixed(0)}',
                valueColor: AppColors.primary),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1),
          ),
          _priceRow(
            _isDowngrade ? 'Due now' : 'Total',
            _isDowngrade ? '৳0' : '৳${_payable.toStringAsFixed(0)}',
            bold: true,
          ),
          if (_isDowngrade && _preview?.currentEndDate != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Takes effect ${_fmtDate(_preview!.currentEndDate!)} (end of current period). No refund.',
                style: TextStyle(fontSize: 12, color: AppColors.grey500),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _priceRow(String label, String value,
      {bool bold = false, Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: bold ? 15 : 13,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                color: bold ? AppColors.black87 : AppColors.grey600)),
        Text(value,
            style: TextStyle(
                fontSize: bold ? 17 : 13,
                fontWeight: bold ? FontWeight.bold : FontWeight.w600,
                color: valueColor ?? AppColors.black87)),
      ],
    );
  }

  // ── Terms ──────────────────────────────────────────────────────────────────
  Widget _termsRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Checkbox(
          value: _agreedTerms,
          activeColor: AppColors.primary,
          onChanged: (v) => setState(() => _agreedTerms = v ?? false),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              'I agree to the Terms of Service, Privacy Policy and Refund Policy.',
              style: TextStyle(fontSize: 12, color: AppColors.grey600),
            ),
          ),
        ),
      ],
    );
  }

  // ── Bottom bar ─────────────────────────────────────────────────────────────
  Widget _bottomBar(bool busy) {
    final canPay = _isDowngrade || _agreedTerms;
    final label = _isDowngrade
        ? 'Schedule Downgrade'
        : _payable <= 0
            ? 'Confirm'
            : 'Pay ৳${_payable.toStringAsFixed(0)}';
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        height: 50,
        child: ElevatedButton(
          onPressed: (busy || !canPay) ? null : _onConfirm,
          style: ElevatedButton.styleFrom(
            backgroundColor:
                _isDowngrade ? Colors.orange.shade700 : AppColors.primary,
            foregroundColor: Colors.white,
            disabledBackgroundColor: AppColors.grey300,
            elevation: 0,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
          ),
          child: busy
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.5, color: Colors.white))
              : Text(label,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────────────
  Widget _card({required Widget child}) => Container(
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
        child: child,
      );

  Widget _badge(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(text,
            style: TextStyle(
                fontSize: 11, fontWeight: FontWeight.w700, color: color)),
      );
}

class _PreviewErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _PreviewErrorCard({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.errorSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, size: 18, color: AppColors.error),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Could not load pricing preview. $message',
              style: const TextStyle(fontSize: 12, color: AppColors.error),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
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
