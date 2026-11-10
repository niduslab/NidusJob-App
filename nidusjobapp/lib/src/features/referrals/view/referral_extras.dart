import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/referrals/provider/referral_provider.dart';
import 'package:nidusjob_mobile/src/features/support/view/support_view.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:url_launcher/url_launcher.dart';

// Social networks keep their own colours, on share rows only
// (design system: brand marks).
const kFacebookBlue = Color(0xFF1877F2);
const _kMessenger = Color(0xFF0084FF);
const _kWhatsApp = Color(0xFF25D366);
const _kX = Color(0xFF000000);
const _kLinkedIn = Color(0xFF0A66C2);
const _kTelegram = Color(0xFF229ED9);

/// Equal-size icon-over-label tile — used for the invite actions and the
/// Facebook share channels so every button lines up and never wraps.
class ReferralActionTile extends StatelessWidget {
  /// Any icon widget — Material `Icon` or Font Awesome `FaIcon` (brands).
  final Widget icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final Color? background;

  const ReferralActionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = AppColors.brand950,
    this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background ?? AppColors.sunken,
      borderRadius: AppRadius.mdAll,
      child: InkWell(
        borderRadius: AppRadius.mdAll,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              vertical: AppSpacing.s12, horizontal: AppSpacing.s4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconTheme(
                data: IconThemeData(size: 22, color: color),
                child: icon,
              ),
              const SizedBox(height: AppSpacing.s8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: AppText.caption.copyWith(
                    color: AppColors.title,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lays [children] out in rows of [perRow] equal columns.
class EqualGrid extends StatelessWidget {
  final List<Widget> children;
  final int perRow;
  final double gap;

  const EqualGrid({
    super.key,
    required this.children,
    this.perRow = 4,
    this.gap = AppSpacing.s8,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < children.length; i += perRow)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : gap),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var j = 0; j < perRow; j++) ...[
                    if (j > 0) SizedBox(width: gap),
                    Expanded(
                      child: i + j < children.length
                          ? children[i + j]
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Opens Facebook's share dialog for [link] (web InviteCard "Share on Facebook").
Future<void> shareOnFacebook(String link) => launchUrl(
  Uri.parse(
    'https://www.facebook.com/sharer/sharer.php'
    '?u=${Uri.encodeComponent(link)}',
  ),
  mode: LaunchMode.externalApplication,
);

// ── Referral rules (web ReferralRules dialog — same text) ────────────────────

class ReferralRulesSheet extends StatelessWidget {
  const ReferralRulesSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const ReferralRulesSheet(),
  );

  static const _companyShould = [
    'Sign up with the company email, like name@company.com. A personal Gmail '
        'or Yahoo address will not count.',
    'Add the company website. The website and the email should belong to the '
        'same company.',
    'Fill up the company profile properly. Legal name, industry, company '
        'size, address and a person we can actually reach.',
    'Be a real business that is hiring right now.',
  ];

  static const _aboutJobs = [
    'Post jobs that are really open, with a real title, real description, '
        'real location and a salary range.',
    'No copy paste posts, no made up jobs, no posting the same job again and '
        'again.',
    'Never ask candidates for money, fees or documents before hiring.',
  ];

  @override
  Widget build(BuildContext context) {
    Widget bullets(List<String> items) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final t in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 5,
                  height: 5,
                  margin: const EdgeInsets.only(top: 8),
                  decoration: const BoxDecoration(
                    color: AppColors.muted,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: AppSpacing.s8),
                Expanded(child: Text(t, style: AppText.body)),
              ],
            ),
          ),
      ],
    );
    Widget heading(String t) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s16, bottom: AppSpacing.s4),
      child: Text(t, style: AppText.subtitle),
    );

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      expand: false,
      builder: (_, scroll) => Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
        ),
        child: ListView(
          controller: scroll,
          padding: EdgeInsets.fromLTRB(
            AppSpacing.s24,
            AppSpacing.s12,
            AppSpacing.s24,
            AppSpacing.s24 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          children: [
            const Center(child: AppSheetHandle()),
            const SizedBox(height: AppSpacing.s16),
            Row(
              children: [
                const AppIconTile(Icons.shield_outlined),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Before you invite a company', style: AppText.title),
                      Text(
                        'We pay for real companies that are really hiring.',
                        style: AppText.caption,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            heading('What the company should do'),
            bullets(_companyShould),
            heading('About the jobs they post'),
            bullets(_aboutJobs),
            const SizedBox(height: AppSpacing.s16),
            Container(
              padding: const EdgeInsets.all(AppSpacing.s16),
              decoration: const BoxDecoration(
                color: AppColors.sunken,
                borderRadius: AppRadius.mdAll,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'What if the company has no company email?',
                    style: AppText.body.copyWith(
                      color: AppColors.title,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  Text(
                    'Many small companies in Bangladesh still run on a '
                    'personal email, and that is okay. In that case they have '
                    'to fill up the whole company profile with correct '
                    'details, and then our team checks it by hand. If '
                    'everything looks real, your credit gets added. This '
                    'check takes longer than a normal referral, so give it '
                    'some time before you ask us about it.',
                    style: AppText.body,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s12),
            Container(
              padding: const EdgeInsets.all(AppSpacing.s16),
              decoration: const BoxDecoration(
                color: AppColors.errorSoft,
                borderRadius: AppRadius.mdAll,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded,
                          size: 18, color: AppColors.errorText),
                      const SizedBox(width: AppSpacing.s8),
                      Expanded(
                        child: Text(
                          'If the information turns out to be wrong',
                          style: AppText.body.copyWith(
                            color: AppColors.errorText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  Text(
                    'We take the reward back and cut it from your wallet. '
                    'This can happen at any time, even after the money is '
                    'credited or already paid out. Your balance can go below '
                    'zero, and cashout stays closed until you clear it. If '
                    'someone keeps doing it on purpose, we remove referral '
                    'access and can restrict the account.',
                    style: AppText.body.copyWith(color: AppColors.title),
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Not sure about a company? ',
                        style: AppText.caption.copyWith(color: AppColors.body),
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.pop(context);
                          context.push(SupportView.routePath);
                        },
                        child: Text(
                          'Ask support first',
                          style: AppText.caption.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.brand700,
                            decoration: TextDecoration.underline,
                            decorationColor: AppColors.brand700,
                          ),
                        ),
                      ),
                      Text(
                        '. Asking costs you nothing, losing a reward does.',
                        style: AppText.caption.copyWith(color: AppColors.body),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s24),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Got it'),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Share our Facebook page (web FacebookShareCard) ──────────────────────────

class FacebookPageShareCard extends ConsumerWidget {
  final String pageUrl;
  final int shareCount;

  const FacebookPageShareCard({
    super.key,
    required this.pageUrl,
    required this.shareCount,
  });

  static const _text =
      'Find jobs and hire talent on NidusJob — follow us on Facebook:';

  Future<void> _share(
    BuildContext context,
    WidgetRef ref,
    String channel,
  ) async {
    final u = Uri.encodeComponent(pageUrl);
    final t = Uri.encodeComponent(_text);
    final url = switch (channel) {
      'facebook' => 'https://www.facebook.com/sharer/sharer.php?u=$u',
      'messenger' => 'fb-messenger://share/?link=$u',
      'whatsapp' => 'https://wa.me/?text=$t%20$u',
      'x' => 'https://twitter.com/intent/tweet?text=$t&url=$u',
      'linkedin' => 'https://www.linkedin.com/sharing/share-offsite/?url=$u',
      'telegram' => 'https://t.me/share/url?url=$u&text=$t',
      'email' =>
        'mailto:?subject=${Uri.encodeComponent('NidusJob on Facebook')}'
            '&body=$t%20$u',
      _ => null, // copy
    };
    if (url == null) {
      await Clipboard.setData(ClipboardData(text: pageUrl));
      if (context.mounted) await context.showCopiedSnackBar('Link copied');
    } else {
      final ok = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!ok && context.mounted) {
        context.showErrorSnackBar(
          channel == 'messenger'
              ? 'Messenger is not installed'
              : 'Could not open the app',
        );
        return;
      }
    }
    // Counts button taps only (Facebook doesn't let us verify real shares).
    await ref.read(referralRepositoryProvider).logFacebookShare(channel);
    ref.invalidate(referralDashboardProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Real brand logos (Font Awesome) in each brand's colour; Email and
    // Copy are ours, so they use the brand teal.
    const channels = <(String, String, Widget, Color)>[
      ('facebook', 'Facebook', FaIcon(FontAwesomeIcons.facebook), kFacebookBlue),
      (
        'messenger',
        'Messenger',
        FaIcon(FontAwesomeIcons.facebookMessenger),
        _kMessenger,
      ),
      ('whatsapp', 'WhatsApp', FaIcon(FontAwesomeIcons.whatsapp), _kWhatsApp),
      ('x', 'Twitter', FaIcon(FontAwesomeIcons.xTwitter), _kX),
      ('linkedin', 'LinkedIn', FaIcon(FontAwesomeIcons.linkedin), _kLinkedIn),
      ('telegram', 'Telegram', FaIcon(FontAwesomeIcons.telegram), _kTelegram),
      ('email', 'Email', Icon(Icons.mail_outline_rounded), AppColors.brand950),
      ('copy', 'Copy', Icon(Icons.link_rounded), AppColors.brand950),
    ];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Share our Facebook page', style: AppText.title),
          const SizedBox(height: AppSpacing.s4),
          Text(
            'Help grow the NidusJob community. Shared $shareCount '
            '${shareCount == 1 ? 'time' : 'times'} from NidusJob.',
            style: AppText.caption,
          ),
          const SizedBox(height: AppSpacing.s12),
          EqualGrid(
            children: [
              for (final (key, label, icon, color) in channels)
                ReferralActionTile(
                  icon: icon,
                  label: label,
                  color: color,
                  onTap: () => _share(context, ref, key),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
