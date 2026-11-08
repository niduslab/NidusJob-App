import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/features/offers/provider/offer_provider.dart';
import 'package:nidusjob_mobile/src/features/offers/view/offer_view.dart';

String taka(double v) => '৳${v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2)}';

/// Ticks every second until [endsAt]. Mirrors web useCountdown: shown only
/// when under 30 days left; "urgent" on the last day.
class OfferCountdown extends StatefulWidget {
  final DateTime endsAt;
  final Color color;
  final double fontSize;

  const OfferCountdown({
    super.key,
    required this.endsAt,
    required this.color,
    this.fontSize = 12,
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
        Icon(Icons.timer_outlined, size: widget.fontSize + 2, color: widget.color),
        const SizedBox(width: 4),
        Text(
          'Ends in $text',
          style: TextStyle(
            fontSize: widget.fontSize,
            fontWeight: FontWeight.w700,
            color: widget.color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

/// Home banner for the top live offer (web OfferTopBar / OfferStickyNote).
/// Nothing renders when there's no offer or the user closed it this session.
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

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: GestureDetector(
        onTap: () => context.push(OfferView.pathFor(offer.slug)),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          decoration: BoxDecoration(
            gradient: c.gradient,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: c.accent.withValues(alpha: 0.25),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (offer.badgeText.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: c.highlight,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          offer.badgeText,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: c.highlightText,
                          ),
                        ),
                      ),
                    Text(
                      offer.title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: c.heroText,
                      ),
                    ),
                    if (offer.subtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        offer.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: c.heroText.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text.rich(
                          TextSpan(children: [
                            if (offer.saved > 0)
                              TextSpan(
                                text: '${taka(offer.originalPrice)}  ',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: c.heroText.withValues(alpha: 0.7),
                                  decoration: TextDecoration.lineThrough,
                                ),
                              ),
                            TextSpan(
                              text: offer.isFree ? 'FREE' : taka(offer.finalPrice),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: c.heroText,
                              ),
                            ),
                          ]),
                        ),
                        if (offer.endsAt != null)
                          OfferCountdown(
                            endsAt: offer.endsAt!,
                            color: c.heroText,
                            fontSize: 11,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  GestureDetector(
                    onTap: () => ref
                        .read(dismissedOffersProvider.notifier)
                        .dismiss(offer.slug),
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Icon(Icons.close_rounded,
                          size: 18,
                          color: c.heroText.withValues(alpha: 0.8)),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Icon(Icons.chevron_right_rounded, color: c.heroText),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
