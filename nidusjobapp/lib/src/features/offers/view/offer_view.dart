import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/offers/model/offer_model.dart';
import 'package:nidusjob_mobile/src/features/offers/provider/offer_provider.dart';
import 'package:nidusjob_mobile/src/features/offers/view/offer_widgets.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/checkout_view.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:url_launcher/url_launcher.dart';

/// Offer page (web /offer/:slug): price, perks, countdown, Claim → checkout
/// with the discount already applied.
class OfferView extends ConsumerStatefulWidget {
  final String slug;
  const OfferView({super.key, required this.slug});

  static const routePath = '/offer/:slug';
  static String pathFor(String slug) => '/offer/$slug';

  @override
  ConsumerState<OfferView> createState() => _OfferViewState();
}

class _OfferViewState extends ConsumerState<OfferView> {
  bool _claiming = false;

  Future<void> _claim() async {
    setState(() => _claiming = true);
    final result =
        await ref.read(offerRepositoryProvider).claim(widget.slug);
    if (!mounted) return;
    setState(() => _claiming = false);
    result.fold(
      (f) => context.showErrorSnackBar(f.message),
      (r) {
        HapticFeedback.mediumImpact();
        context.push(
          CheckoutView.routePath,
          extra: CheckoutArgs.subscription(r.plan, autoCoupon: r.coupon),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(offerBySlugProvider(widget.slug));
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: const AppHeader(title: 'Special Offer', showBell: false),
      body: async.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              'This offer is no longer available.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.grey600),
            ),
          ),
        ),
        data: (o) => _content(o),
      ),
    );
  }

  Widget _content(OfferModel o) {
    final c = o.colors;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: c.gradient,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (o.badgeText.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: c.highlight,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(o.badgeText,
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: c.highlightText)),
                      ),
                    const SizedBox(height: 10),
                    Text(o.title,
                        style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: c.heroText)),
                    if (o.subtitle.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(o.subtitle,
                          style: TextStyle(
                              fontSize: 14,
                              height: 1.4,
                              color: c.heroText.withValues(alpha: 0.85))),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(o.isFree ? 'FREE' : taka(o.finalPrice),
                            style: TextStyle(
                                fontSize: 34,
                                fontWeight: FontWeight.w900,
                                color: c.heroText)),
                        const SizedBox(width: 10),
                        if (o.saved > 0)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text(taka(o.originalPrice),
                                style: TextStyle(
                                  fontSize: 16,
                                  color: c.heroText.withValues(alpha: 0.7),
                                  decoration: TextDecoration.lineThrough,
                                )),
                          ),
                      ],
                    ),
                    if (o.planName.isNotEmpty)
                      Text(o.planName,
                          style: TextStyle(
                              fontSize: 13,
                              color: c.heroText.withValues(alpha: 0.85))),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (o.discountPercentage > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: c.heroText.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${o.discountPercentage.round()}% OFF'
                              '${o.saved > 0 ? ' · save ${taka(o.saved)}' : ''}',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: c.heroText),
                            ),
                          ),
                        if (o.endsAt != null)
                          OfferCountdown(endsAt: o.endsAt!, color: c.heroText),
                      ],
                    ),
                  ],
                ),
              ),
              if (o.highlights.isNotEmpty) ...[
                const SizedBox(height: 16),
                _Card(
                  title: "What's included",
                  child: Column(
                    children: [
                      for (final h in o.highlights)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.check_circle_rounded,
                                  size: 18, color: c.accent),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(h,
                                    style: TextStyle(
                                        fontSize: 13,
                                        color: AppColors.grey700)),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              if (o.couponCode.isNotEmpty) ...[
                const SizedBox(height: 12),
                _Card(
                  title: 'Coupon code',
                  child: Row(
                    children: [
                      Expanded(
                        child: SelectableText(o.couponCode,
                            style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.2)),
                      ),
                      Text('Applied automatically',
                          style: TextStyle(
                              fontSize: 11, color: AppColors.grey500)),
                    ],
                  ),
                ),
              ],
              if (o.supportPhone.isNotEmpty || o.supportEmail.isNotEmpty) ...[
                const SizedBox(height: 12),
                _Card(
                  title: 'Need help?',
                  child: Wrap(
                    spacing: 8,
                    children: [
                      if (o.supportPhone.isNotEmpty)
                        TextButton.icon(
                          onPressed: () => launchUrl(
                              Uri(scheme: 'tel', path: o.supportPhone)),
                          icon: const Icon(Icons.call_outlined, size: 18),
                          label: Text(o.supportPhone),
                        ),
                      if (o.supportEmail.isNotEmpty)
                        TextButton.icon(
                          onPressed: () => launchUrl(
                              Uri(scheme: 'mailto', path: o.supportEmail)),
                          icon: const Icon(Icons.mail_outline_rounded,
                              size: 18),
                          label: Text(o.supportEmail),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.grey200)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _claiming || o.isExpired ? null : _claim,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: c.accent,
                        foregroundColor: c.accentText,
                        disabledBackgroundColor: AppColors.grey200,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      child: _claiming
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: c.accentText),
                            )
                          : Text(
                              o.isExpired ? 'This offer has ended' : o.ctaText,
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w800),
                            ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    o.isFree
                        ? 'No payment needed to activate.'
                        : 'Discount applied automatically at checkout.',
                    style: TextStyle(fontSize: 11, color: AppColors.grey500),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  final String title;
  final Widget child;
  const _Card({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.grey200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style:
                  const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}
