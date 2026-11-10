import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/offers/model/offer_model.dart';
import 'package:nidusjob_mobile/src/features/offers/provider/offer_provider.dart';
import 'package:nidusjob_mobile/src/features/offers/view/offer_widgets.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/checkout_view.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/plans_view.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';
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
      backgroundColor: AppColors.canvas,
      appBar: const AppHeader(title: 'Special offer', showBell: false),
      body: async.when(
        loading: () => const _OfferSkeleton(),
        error: (e, _) => AppEmptyState(
          icon: Icons.local_offer_outlined,
          title: 'This offer is no longer available',
          message: 'It may have ended. See our plans for current prices.',
          actionLabel: 'See plans',
          onAction: () => context.push(PlansView.routePath),
        ),
        data: (o) => _content(o),
      ),
    );
  }

  Widget _content(OfferModel o) {
    final c = o.colors;
    final soft = c.heroText.withValues(alpha: 0.8);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.s16),
            children: [
              // ── Hero: flat card in the offer's colour ──
              Container(
                padding: const EdgeInsets.all(AppSpacing.s24),
                decoration: BoxDecoration(
                  color: c.solid,
                  borderRadius: AppRadius.lgAll,
                  border: c.isLight ? Border.all(color: AppColors.border) : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (o.badgeText.isNotEmpty) ...[
                      OfferBadge(text: o.badgeText, colors: c),
                      const SizedBox(height: AppSpacing.s12),
                    ],
                    Text(o.title,
                        style: AppText.headline.copyWith(color: c.heroText)),
                    if (o.subtitle.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.s4),
                      Text(o.subtitle,
                          style: AppText.body.copyWith(color: soft)),
                    ],
                    const SizedBox(height: AppSpacing.s16),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.end,
                      spacing: AppSpacing.s8,
                      children: [
                        Text(o.isFree ? 'Free' : taka(o.finalPrice),
                            style: AppText.display.copyWith(color: c.heroText)),
                        if (o.saved > 0)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              taka(o.originalPrice),
                              style: AppText.subtitle.copyWith(
                                fontWeight: FontWeight.w400,
                                color: soft,
                                decoration: TextDecoration.lineThrough,
                                decorationColor: soft,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (o.planName.isNotEmpty)
                      Text(o.planName,
                          style: AppText.label.copyWith(color: soft)),
                    const SizedBox(height: AppSpacing.s12),
                    Wrap(
                      spacing: AppSpacing.s12,
                      runSpacing: AppSpacing.s8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (o.discountPercentage > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.s8, vertical: 2),
                            decoration: BoxDecoration(
                              color: c.heroText.withValues(alpha: 0.14),
                              borderRadius: AppRadius.smAll,
                            ),
                            child: Text(
                              '${o.discountPercentage.round()}% off'
                              '${o.saved > 0 ? ' · save ${taka(o.saved)}' : ''}',
                              style: AppText.caption.copyWith(
                                  fontWeight: FontWeight.w600,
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
                const SizedBox(height: AppSpacing.s12),
                _Card(
                  title: "What's included",
                  child: Column(
                    children: [
                      for (final h in o.highlights)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.s4),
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
                                child: Text(h,
                                    style: AppText.body
                                        .copyWith(color: AppColors.title)),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              if (o.couponCode.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.s12),
                _Card(
                  title: 'Coupon code',
                  child: Row(
                    children: [
                      Expanded(
                        child: SelectableText(
                          o.couponCode,
                          style: AppText.subtitle.copyWith(letterSpacing: 1.2),
                        ),
                      ),
                      const AppStatusChip(
                        label: 'Applied automatically',
                        tone: AppTone.success,
                        icon: Icons.check_rounded,
                      ),
                    ],
                  ),
                ),
              ],
              if (o.supportPhone.isNotEmpty || o.supportEmail.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.s12),
                _Card(
                  title: 'Need help?',
                  child: Wrap(
                    spacing: AppSpacing.s8,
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
        // ── Claim bar ──
        DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s12,
                  AppSpacing.s16, AppSpacing.s12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _claiming || o.isExpired ? null : _claim,
                      // The CTA keeps the offer's own accent (admin design).
                      style: FilledButton.styleFrom(
                        backgroundColor: c.accent,
                        foregroundColor: c.accentText,
                      ),
                      child: _claiming
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: c.accentText),
                            )
                          : Text(o.isExpired
                              ? 'This offer has ended'
                              : o.ctaText),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  Text(
                    o.isFree
                        ? 'No payment needed to activate.'
                        : 'Discount applied automatically at checkout.',
                    style: AppText.caption,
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
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.title),
          const SizedBox(height: AppSpacing.s8),
          child,
        ],
      ),
    );
  }
}

class _OfferSkeleton extends StatelessWidget {
  const _OfferSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.s16),
      children: const [
        SkeletonBox(height: 240, radius: AppRadius.lgAll),
        SizedBox(height: AppSpacing.s12),
        SkeletonBox(height: 140, radius: AppRadius.lgAll),
      ],
    );
  }
}
