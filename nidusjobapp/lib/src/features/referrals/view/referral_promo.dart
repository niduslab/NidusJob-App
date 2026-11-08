import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/referrals/model/referral_model.dart';
import 'package:nidusjob_mobile/src/features/referrals/provider/referral_provider.dart';
import 'package:nidusjob_mobile/src/features/referrals/view/refer_earn_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _teal = Color(0xFF004744);
const _green = Color(0xFF16A34A);

// ── Home banner ──────────────────────────────────────────────────────────────

/// Always-on Refer & Earn card for Home. Hidden while loading, on error, or
/// when the program is paused / not enabled for this user.
class ReferEarnBanner extends ConsumerWidget {
  const ReferEarnBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(referralDashboardProvider).asData?.value;
    if (d == null || !d.canShare) return const SizedBox.shrink();

    final subtitle = d.total > 0
        ? 'You invited ${d.total} · ${taka(d.balance)} in wallet'
        : 'Earn ${taka(d.program.reward)} for every friend who joins';

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Material(
        color: const Color(0xFFECFDF3),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => context.push(ReferEarnView.routePath),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFBBF7D0)),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.card_giftcard_rounded,
                    color: _green,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Refer & Earn',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: _teal,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.grey700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: _green,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'Invite',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Popup (web ReferEarnModal) ───────────────────────────────────────────────

const _kLastShown = 'refer_promo_last_shown_ms';
const _kNever = 'refer_promo_never';
const _kEvery = Duration(days: 3);

/// Web shows its modal on every dashboard visit; on mobile that's too much.
/// Here: at most once every [_kEvery], never after "Don't show again", and
/// only when the user can actually refer.
Future<void> maybeShowReferEarnPromo(
  BuildContext context,
  WidgetRef ref,
) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_kNever) ?? false) return;
    final last = prefs.getInt(_kLastShown) ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - last < _kEvery.inMilliseconds) return;

    final d = await ref.read(referralDashboardProvider.future);
    if (!d.canShare || !context.mounted) return;
    // Don't stack on top of another screen/dialog the user already opened.
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;

    await prefs.setInt(_kLastShown, now);
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      useRootNavigator: true,
      builder: (_) => _ReferEarnPromoDialog(program: d.program),
    );
  } catch (_) {
    // Promo is optional — never break Home over it.
  }
}

class _ReferEarnPromoDialog extends StatelessWidget {
  final ReferralProgram program;
  const _ReferEarnPromoDialog({required this.program});

  Future<void> _never(BuildContext context) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kNever, true);
    } catch (_) {}
    if (context.mounted) Navigator.of(context).pop();
  }

  void _open(BuildContext context) {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push(ReferEarnView.routePath);
  }

  @override
  Widget build(BuildContext context) {
    final threshold = program.completionThreshold;
    final steps = <(IconData, Color, Color, String, String)>[
      (
        Icons.person_add_alt_1_outlined,
        _green,
        const Color(0xFFDCFCE7),
        'Sign up',
        'Complete your job seeker profile.',
      ),
      (
        Icons.link_rounded,
        const Color(0xFF2563EB),
        const Color(0xFFDBEAFE),
        'Get your link',
        'Open Refer & Earn to get your link.',
      ),
      (
        Icons.share_outlined,
        const Color(0xFFF59E0B),
        const Color(0xFFFEF3C7),
        'Share & invite',
        'Share your link with your peers.',
      ),
      (
        Icons.emoji_events_outlined,
        const Color(0xFF7C3AED),
        const Color(0xFFEDE9FE),
        'Earn',
        threshold > 0
            ? 'Get paid when they complete $threshold% of their profile.'
            : 'Get paid for every verified referral.',
      ),
    ];

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Brand
                Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        'assets/images/logomini.png',
                        width: 20,
                        height: 20,
                      ),
                      const SizedBox(width: 6),
                      const Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: 'Nidus',
                              style: TextStyle(color: AppColors.textDark),
                            ),
                            TextSpan(
                              text: 'Job',
                              style: TextStyle(color: _green),
                            ),
                          ],
                        ),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                // Badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFBBF7D0)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.groups_outlined, size: 14, color: _green),
                      SizedBox(width: 4),
                      Text(
                        'REFER & EARN',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: _green,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // Hero
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Refer. Earn.',
                            style: TextStyle(
                              fontSize: 26,
                              height: 1.1,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textDark,
                            ),
                          ),
                          Text(
                            'Win Big!',
                            style: TextStyle(
                              fontSize: 26,
                              height: 1.15,
                              fontWeight: FontWeight.w900,
                              color: _green,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Invite your friends and earn exciting rewards.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 76,
                      height: 76,
                      decoration: const BoxDecoration(
                        color: Color(0xFFDCFCE7),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.card_giftcard_rounded,
                        size: 42,
                        color: _green,
                      ),
                    ),
                  ],
                ),
                // Cash reward (live amount from the program, not hard-coded)
                if (program.reward > 0) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFBBF7D0)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'CASH REWARD',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textDark,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'For every friend who joins with your link '
                                'and completes their profile, you receive',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.grey700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          taka(program.reward),
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: _green,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                const Center(
                  child: Text(
                    'How it works',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                // Steps — 2×2 so the text has room on phones.
                for (var i = 0; i < steps.length; i += 2) ...[
                  if (i > 0) const SizedBox(height: 10),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _Step(index: i + 1, step: steps[i]),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _Step(index: i + 2, step: steps[i + 1]),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: () => _open(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _green,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Start referring',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 4),
                Center(
                  child: TextButton(
                    onPressed: () => _never(context),
                    child: Text(
                      "Don't show again",
                      style: TextStyle(fontSize: 13, color: AppColors.grey600),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 10,
            right: 10,
            child: Material(
              color: const Color(0xFFF3F4F6),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.of(context).pop(),
                child: const Padding(
                  padding: EdgeInsets.all(6),
                  child: Icon(
                    Icons.close_rounded,
                    size: 20,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final int index;
  final (IconData, Color, Color, String, String) step;
  const _Step({required this.index, required this.step});

  @override
  Widget build(BuildContext context) {
    final (icon, fg, bg, title, desc) = step;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.grey200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 19, color: fg),
              ),
              const Spacer(),
              CircleAvatar(
                radius: 10,
                backgroundColor: fg,
                child: Text(
                  '$index',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 2),
          Text(desc, style: TextStyle(fontSize: 11, color: AppColors.grey600)),
        ],
      ),
    );
  }
}
