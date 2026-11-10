import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/referrals/model/referral_model.dart';
import 'package:nidusjob_mobile/src/features/referrals/provider/referral_provider.dart';
import 'package:nidusjob_mobile/src/features/referrals/view/refer_earn_view.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _teal = AppColors.brand950;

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
      padding: const EdgeInsets.only(top: AppSpacing.s24),
      child: Material(
        color: AppColors.mint50,
        borderRadius: AppRadius.lgAll,
        child: InkWell(
          borderRadius: AppRadius.lgAll,
          onTap: () => context.push(ReferEarnView.routePath),
          child: Container(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.s16, AppSpacing.s16, AppSpacing.s12, AppSpacing.s16),
            decoration: BoxDecoration(
              borderRadius: AppRadius.lgAll,
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: AppColors.mint50,
                    borderRadius: AppRadius.mdAll,
                  ),
                  child: const Icon(
                    Icons.card_giftcard_rounded,
                    color: AppColors.successText,
                    size: 24,
                  ),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Refer & Earn',
                        style: AppText.subtitle.copyWith(color: _teal),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(color: AppColors.body),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.s8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s12,
                    vertical: 7,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.brand950,
                    borderRadius: AppRadius.mdAll,
                  ),
                  child: Text(
                    'Invite',
                    style: AppText.caption.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.surface,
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
      builder: (_) => ReferEarnPromoDialog(program: d.program),
    );
  } catch (_) {
    // Promo is optional — never break Home over it.
  }
}

/// The promo itself: one brand treatment — calm white dialog, a flat
/// `brand950` reward banner, and four steps with the same neutral tile.
@visibleForTesting
class ReferEarnPromoDialog extends StatelessWidget {
  final ReferralProgram program;
  const ReferEarnPromoDialog({super.key, required this.program});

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
    final steps = <(IconData, String, String)>[
      (
        Icons.person_add_alt_1_outlined,
        'Sign up',
        'Complete your job seeker profile.',
      ),
      (
        Icons.link_rounded,
        'Get your link',
        'Open Refer & Earn to get your link.',
      ),
      (
        Icons.share_outlined,
        'Share & invite',
        'Share your link with your peers.',
      ),
      (
        Icons.emoji_events_outlined,
        'Earn',
        threshold > 0
            ? 'Get paid when they complete $threshold% of their profile.'
            : 'Get paid for every verified referral.',
      ),
    ];

    return Dialog(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s24, vertical: AppSpacing.s24),
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
      child: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.s24, AppSpacing.s24, AppSpacing.s24, AppSpacing.s12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Brand — the logo file as is, plus the name in one colour.
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/images/logomini.png',
                      width: 20,
                      height: 20,
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    Text(
                      'NidusJob',
                      style: AppText.subtitle.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s16),
                const AppStatusChip(
                  label: 'Refer & Earn',
                  tone: AppTone.brand,
                  icon: Icons.groups_outlined,
                ),
                const SizedBox(height: AppSpacing.s12),
                // Hero
                Text.rich(
                  TextSpan(
                    children: [
                      const TextSpan(text: 'Refer. Earn.\n'),
                      TextSpan(
                        text: 'Win big.',
                        style: AppText.display.copyWith(
                          color: AppColors.brand700,
                        ),
                      ),
                    ],
                  ),
                  style: AppText.display,
                ),
                const SizedBox(height: AppSpacing.s8),
                Text(
                  'Invite your friends and earn rewards.',
                  style: AppText.body,
                ),
                // Cash reward (live amount from the program, not hard-coded)
                if (program.reward > 0) ...[
                  const SizedBox(height: AppSpacing.s16),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.s16),
                    decoration: const BoxDecoration(
                      color: AppColors.brand950,
                      borderRadius: AppRadius.mdAll,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Cash reward',
                                style: AppText.label.copyWith(
                                  color: AppColors.surface,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'For every friend who joins with your link '
                                'and completes their profile, you receive',
                                style: AppText.caption.copyWith(
                                  color:
                                      AppColors.surface.withValues(alpha: 0.85),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s12),
                        Text(
                          taka(program.reward),
                          style: AppText.headline.copyWith(
                            color: AppColors.mint200,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.s24),
                Text('How it works', style: AppText.subtitle),
                const SizedBox(height: AppSpacing.s12),
                // Steps — 2×2 so the text has room on phones.
                for (var i = 0; i < steps.length; i += 2) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.s8),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _Step(index: i + 1, step: steps[i]),
                        ),
                        const SizedBox(width: AppSpacing.s8),
                        Expanded(
                          child: _Step(index: i + 2, step: steps[i + 1]),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.s24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => _open(context),
                    child: const Text('Start referring'),
                  ),
                ),
                const SizedBox(height: AppSpacing.s4),
                Center(
                  child: TextButton(
                    onPressed: () => _never(context),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.muted,
                    ),
                    child: const Text("Don't show again"),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: AppSpacing.s8,
            right: AppSpacing.s8,
            child: IconButton(
              tooltip: 'Close',
              onPressed: () => Navigator.of(context).pop(),
              style: IconButton.styleFrom(
                backgroundColor: AppColors.sunken,
                foregroundColor: AppColors.title,
              ),
              icon: const Icon(Icons.close_rounded, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

/// One "how it works" step: neutral card, `sunken` icon tile with a
/// `brand950` icon, and the step number in a small `brand950` circle.
class _Step extends StatelessWidget {
  final int index;
  final (IconData, String, String) step;
  const _Step({required this.index, required this.step});

  @override
  Widget build(BuildContext context) {
    final (icon, title, desc) = step;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIconTile(icon, size: 36),
              const Spacer(),
              Container(
                width: 20,
                height: 20,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.brand950,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$index',
                  style: AppText.micro.copyWith(color: AppColors.surface),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            title,
            style: AppText.label.copyWith(
              color: AppColors.title,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(desc, style: AppText.caption),
        ],
      ),
    );
  }
}
