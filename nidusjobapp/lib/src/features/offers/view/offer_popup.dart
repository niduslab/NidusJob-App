import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/offers/model/offer_model.dart';
import 'package:nidusjob_mobile/src/features/offers/provider/offer_provider.dart';
import 'package:nidusjob_mobile/src/features/offers/view/offer_view.dart';
import 'package:nidusjob_mobile/src/features/offers/view/offer_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

const _kLastShownPrefix = 'offer_popup_last_';

/// The web shows its "modal" offer on every page load until closed. On the
/// phone that would be every app start, so the app shows each offer at most
/// once a day.
const kOfferPopupEvery = Duration(hours: 24);

bool _shownThisSession = false;

/// Opens the pop-up for the top live "modal" offer (web OfferModal) when
/// there is one and it wasn't shown in the last [kOfferPopupEvery]. Returns
/// true when it opened, so Home can skip its other promo this time.
Future<bool> maybeShowOfferPopup(BuildContext context, WidgetRef ref) async {
  if (_shownThisSession) return false;
  try {
    final offers = await ref.read(popupOffersProvider.future);
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now().millisecondsSinceEpoch;
    final offer = offers.where((o) {
      if (o.isExpired) return false;
      final last = prefs.getInt('$_kLastShownPrefix${o.slug}') ?? 0;
      return now - last >= kOfferPopupEvery.inMilliseconds;
    }).firstOrNull;
    if (offer == null || !context.mounted) return false;
    // Don't stack on top of a screen or dialog the user already opened.
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return false;

    _shownThisSession = true;
    await prefs.setInt('$_kLastShownPrefix${offer.slug}', now);
    if (!context.mounted) return false;
    showDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierColor: AppColors.title.withValues(alpha: 0.6),
      builder: (_) => OfferPopup(offer: offer),
    );
    return true;
  } catch (_) {
    return false; // A promo must never break Home.
  }
}

@visibleForTesting
void resetOfferPopupSession() => _shownThisSession = false;

/// Web OfferModal for the phone: the offer's colour on top (badge, "% OFF",
/// title), then plan, price, coupon code, time left, the three claim steps,
/// the main button (opens the offer page, which claims it) and help contacts.
class OfferPopup extends StatefulWidget {
  final OfferModel offer;
  const OfferPopup({super.key, required this.offer});

  @override
  State<OfferPopup> createState() => _OfferPopupState();
}

class _OfferPopupState extends State<OfferPopup> {
  bool _copied = false;

  OfferModel get o => widget.offer;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: o.couponCode));
    if (!mounted) return;
    setState(() => _copied = true);
    await Future<void>.delayed(const Duration(milliseconds: 1800));
    if (mounted) setState(() => _copied = false);
  }

  void _claim() {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push(OfferView.pathFor(o.slug));
  }

  void _open(Uri uri) => launchUrl(uri);

  @override
  Widget build(BuildContext context) {
    final c = o.colors;
    final soft = c.heroText.withValues(alpha: 0.85);
    final pct = o.discountPercentage.round();

    return Dialog(
      insetPadding: const EdgeInsets.all(AppSpacing.s16),
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Top: offer colour ──
              Container(
                color: c.solid,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s16,
                  AppSpacing.s16,
                  AppSpacing.s16,
                  AppSpacing.s24,
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      top: 4,
                      left: 0,
                      child: Icon(
                        Icons.card_giftcard_rounded,
                        size: 22,
                        color: soft,
                      ),
                    ),
                    Positioned(
                      top: -6,
                      right: -6,
                      child: IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.of(context).pop(),
                        style: IconButton.styleFrom(
                          backgroundColor: c.heroText.withValues(alpha: 0.14),
                          minimumSize: const Size(36, 36),
                        ),
                        icon: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: c.heroText,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s32,
                      ),
                      child: Column(
                        children: [
                          if (o.badgeText.isNotEmpty) ...[
                            OfferBadge(
                              text: o.badgeText.toUpperCase(),
                              colors: c,
                            ),
                            const SizedBox(height: AppSpacing.s8),
                          ],
                          if (pct > 0)
                            Text(
                              '$pct% OFF',
                              style: AppText.display.copyWith(
                                color: c.heroText,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          Text(
                            o.title,
                            textAlign: TextAlign.center,
                            style: AppText.title.copyWith(color: c.heroText),
                          ),
                          if (o.subtitle.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              o.subtitle,
                              textAlign: TextAlign.center,
                              style: AppText.caption.copyWith(color: soft),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // ── Body ──
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s16,
                  AppSpacing.s16,
                  AppSpacing.s16,
                  AppSpacing.s8,
                ),
                child: Column(
                  children: [
                    if (o.planName.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s12,
                          vertical: 2,
                        ),
                        decoration: const BoxDecoration(
                          color: AppColors.brand50,
                          borderRadius: AppRadius.fullAll,
                        ),
                        child: Text(
                          o.planName,
                          style: AppText.label.copyWith(
                            color: AppColors.brand950,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.s8),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.s8,
                      runSpacing: AppSpacing.s4,
                      children: [
                        if (o.saved > 0)
                          Text(
                            taka(o.originalPrice),
                            style: AppText.body.copyWith(
                              color: AppColors.muted,
                              decoration: TextDecoration.lineThrough,
                              decorationColor: AppColors.muted,
                            ),
                          ),
                        Text(
                          o.isFree ? 'FREE' : taka(o.finalPrice),
                          style: AppText.headline.copyWith(color: c.accent),
                        ),
                        if (o.saved > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.s8,
                              vertical: 2,
                            ),
                            decoration: const BoxDecoration(
                              color: AppColors.mint50,
                              borderRadius: AppRadius.fullAll,
                            ),
                            child: Text(
                              'You save ${taka(o.saved)}',
                              style: AppText.caption.copyWith(
                                color: AppColors.successText,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (o.couponCode.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.s12),
                      Semantics(
                        button: true,
                        label: 'Coupon ${o.couponCode}, copy',
                        excludeSemantics: true,
                        child: Material(
                          color: AppColors.sunken,
                          shape: RoundedRectangleBorder(
                            borderRadius: AppRadius.mdAll,
                            side: BorderSide(color: c.accent, width: 1.5),
                          ),
                          child: InkWell(
                            onTap: _copy,
                            borderRadius: AppRadius.mdAll,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.s16,
                                vertical: 6,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    o.couponCode,
                                    style: AppText.subtitle.copyWith(
                                      letterSpacing: 3,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.s12),
                                  Icon(
                                    _copied
                                        ? Icons.check_rounded
                                        : Icons.copy_rounded,
                                    size: 14,
                                    color: _copied ? c.accent : AppColors.body,
                                  ),
                                  const SizedBox(width: AppSpacing.s4),
                                  Text(
                                    _copied ? 'Copied!' : 'Copy',
                                    style: AppText.caption.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: _copied
                                          ? c.accent
                                          : AppColors.body,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s4),
                      Text(
                        'Already added for you at checkout.',
                        style: AppText.caption,
                      ),
                    ],
                    if (o.endsAt != null) ...[
                      const SizedBox(height: AppSpacing.s8),
                      OfferCountdown(
                        endsAt: o.endsAt!,
                        color: AppColors.errorText,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.s16),
                    const _Steps(),
                    const SizedBox(height: AppSpacing.s16),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: c.accent,
                          foregroundColor: c.accentText,
                          shape: const RoundedRectangleBorder(
                            borderRadius: AppRadius.mdAll,
                          ),
                        ),
                        onPressed: _claim,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                o.ctaText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.s8),
                            const Icon(Icons.arrow_forward_rounded, size: 18),
                          ],
                        ),
                      ),
                    ),
                    if (o.supportPhone.isNotEmpty ||
                        o.supportEmail.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.s8),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpacing.s4,
                        children: [
                          Text(
                            'Need help?',
                            style: AppText.caption.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (o.supportPhone.isNotEmpty)
                            _Contact(
                              icon: Icons.phone_outlined,
                              label: o.supportPhone,
                              onTap: () => _open(
                                Uri(
                                  scheme: 'tel',
                                  path: o.supportPhone.replaceAll(
                                    RegExp(r'[^\d+]'),
                                    '',
                                  ),
                                ),
                              ),
                            ),
                          if (o.supportEmail.isNotEmpty)
                            _Contact(
                              icon: Icons.mail_outline_rounded,
                              label: o.supportEmail,
                              onTap: () => _open(
                                Uri(scheme: 'mailto', path: o.supportEmail),
                              ),
                            ),
                        ],
                      ),
                    ],
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.muted,
                      ),
                      child: const Text('Maybe later'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Claim → Auto-applied → Activate (web "how it works" strip).
class _Steps extends StatelessWidget {
  const _Steps();

  static const _steps = [
    (Icons.login_rounded, 'Claim'),
    (Icons.auto_awesome_outlined, 'Auto-applied'),
    (Icons.card_giftcard_rounded, 'Activate'),
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < _steps.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s4,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                borderRadius: AppRadius.smAll,
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(_steps[i].$1, size: 14, color: AppColors.brand600),
                  const SizedBox(width: AppSpacing.s4),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${i + 1}. ${_steps[i].$2}',
                        maxLines: 1,
                        style: AppText.micro.copyWith(
                          color: AppColors.title,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _Contact extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _Contact({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.smAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: AppColors.brand700),
            const SizedBox(width: 3),
            Text(
              label,
              style: AppText.caption.copyWith(
                color: AppColors.brand700,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
