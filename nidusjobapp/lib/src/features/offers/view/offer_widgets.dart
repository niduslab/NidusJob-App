import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/offers/model/offer_model.dart';
import 'package:nidusjob_mobile/src/features/offers/provider/offer_provider.dart';
import 'package:nidusjob_mobile/src/features/offers/view/offer_view.dart';

final _whole = NumberFormat('#,##0', 'en_US');
final _cents = NumberFormat('#,##0.00', 'en_US');

/// Taka with the symbol and thousands separators: "৳1,500", "৳99.50".
String taka(double v) =>
    '৳${(v == v.roundToDouble() ? _whole : _cents).format(v)}';

/// Ticks every second until [endsAt]. Mirrors web useCountdown: shown only
/// when under 30 days left; "urgent" on the last day.
class OfferCountdown extends StatefulWidget {
  final DateTime endsAt;
  final Color color;

  const OfferCountdown({
    super.key,
    required this.endsAt,
    required this.color,
  });

  @override
  State<OfferCountdown> createState() => _OfferCountdownState();
}

class _OfferCountdownState extends State<OfferCountdown> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.endsAt.difference(DateTime.now());
    if (left.isNegative || left.inDays >= 30) return const SizedBox.shrink();
    String two(int n) => n.toString().padLeft(2, '0');
    final text = '${left.inDays > 0 ? '${left.inDays}d ' : ''}'
        '${two(left.inHours % 24)}:${two(left.inMinutes % 60)}:'
        '${two(left.inSeconds % 60)}';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.timer_outlined, size: 14, color: widget.color),
        const SizedBox(width: AppSpacing.s4),
        Text(
          'Ends in $text',
          style: AppText.caption.copyWith(
            fontWeight: FontWeight.w600,
            color: widget.color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

/// Small rounded label in the offer's highlight colour ("50% OFF").
class OfferBadge extends StatelessWidget {
  final String text;
  final OfferTheme colors;
  const OfferBadge({super.key, required this.text, required this.colors});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: 2),
      decoration: BoxDecoration(
        color: colors.highlight,
        borderRadius: AppRadius.fullAll,
      ),
      child: Text(
        text,
        style: AppText.caption.copyWith(
          fontWeight: FontWeight.w700,
          color: colors.highlightText,
        ),
      ),
    );
  }
}

/// Home / Plans banner for the top live offer (web OfferTopBar /
/// OfferStickyNote). Flat card in the offer's colour (the admin picks the
/// design). Nothing renders when there's no offer or the user closed it
/// this session.
class OfferBanner extends ConsumerWidget {
  const OfferBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dismissed = ref.watch(dismissedOffersProvider);
    final offer = ref
        .watch(activeOffersProvider)
        .asData
        ?.value
        .where((o) => !dismissed.contains(o.slug) && !o.isExpired)
        .firstOrNull;
    if (offer == null) return const SizedBox.shrink();
    final c = offer.colors;
    final soft = c.heroText.withValues(alpha: 0.8);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s24),
      child: Material(
        color: c.solid,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.lgAll,
          side: c.isLight
              ? const BorderSide(color: AppColors.border)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(OfferView.pathFor(offer.slug)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.s16, AppSpacing.s12, AppSpacing.s4, AppSpacing.s16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.s4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (offer.badgeText.isNotEmpty) ...[
                          OfferBadge(text: offer.badgeText, colors: c),
                          const SizedBox(height: AppSpacing.s8),
                        ],
                        Text(
                          offer.title,
                          style: AppText.subtitle.copyWith(color: c.heroText),
                        ),
                        if (offer.subtitle.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            offer.subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.caption.copyWith(color: soft),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.s8),
                        Wrap(
                          spacing: AppSpacing.s12,
                          runSpacing: AppSpacing.s4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text.rich(
                              TextSpan(children: [
                                if (offer.saved > 0)
                                  TextSpan(
                                    text: '${taka(offer.originalPrice)}  ',
                                    style: AppText.caption.copyWith(
                                      color: soft,
                                      decoration: TextDecoration.lineThrough,
                                      decorationColor: soft,
                                    ),
                                  ),
                                TextSpan(
                                  text: offer.isFree
                                      ? 'Free'
                                      : taka(offer.finalPrice),
                                  style: AppText.title
                                      .copyWith(color: c.heroText),
                                ),
                              ]),
                            ),
                            if (offer.endsAt != null)
                              OfferCountdown(
                                endsAt: offer.endsAt!,
                                color: c.heroText,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Column(
                  children: [
                    IconButton(
                      tooltip: 'Dismiss offer',
                      onPressed: () => ref
                          .read(dismissedOffersProvider.notifier)
                          .dismiss(offer.slug),
                      icon: Icon(Icons.close_rounded, size: 20, color: soft),
                    ),
                    Icon(Icons.chevron_right_rounded, color: c.heroText),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
