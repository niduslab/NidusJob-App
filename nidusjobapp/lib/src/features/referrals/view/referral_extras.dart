import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/referrals/provider/referral_provider.dart';
import 'package:nidusjob_mobile/src/features/support/view/support_view.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:url_launcher/url_launcher.dart';

const _teal = Color(0xFF004744);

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
    this.color = _teal,
    this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background ?? const Color(0xFFF4F6F9),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconTheme(
                data: IconThemeData(size: 22, color: color),
                child: icon,
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.grey700,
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
    this.gap = 8,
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
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 7),
                  child: Icon(Icons.circle, size: 5, color: AppColors.grey500),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    t,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: AppColors.grey700,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
    Widget heading(String t) => Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 4),
      child: Text(
        t,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
      ),
    );

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      expand: false,
      builder: (_, scroll) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: ListView(
          controller: scroll,
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            20 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.shield_outlined,
                    color: Colors.red.shade600,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Before you invite a company',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'We pay for real companies that are really hiring.',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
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
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'What if the company has no company email?',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Many small companies in Bangladesh still run on a '
                    'personal email, and that is okay. In that case they have '
                    'to fill up the whole company profile with correct '
                    'details, and then our team checks it by hand. If '
                    'everything looks real, your credit gets added. This '
                    'check takes longer than a normal referral, so give it '
                    'some time before you ask us about it.',
                    style: TextStyle(fontSize: 13, height: 1.45),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.grey200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'If the information turns out to be wrong',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Colors.red.shade700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'We take the reward back and cut it from your wallet. '
                    'This can happen at any time, even after the money is '
                    'credited or already paid out. Your balance can go below '
                    'zero, and cashout stays closed until you clear it. If '
                    'someone keeps doing it on purpose, we remove referral '
                    'access and can restrict the account.',
                    style: TextStyle(fontSize: 13, height: 1.45),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Not sure about a company? ',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.grey600,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.pop(context);
                          context.push(SupportView.routePath);
                        },
                        child: const Text(
                          'Ask support first',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _teal,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                      Text(
                        '. Asking costs you nothing, losing a reward does.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.grey600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: _teal,
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Got it',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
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
    // Real brand logos (Font Awesome) in each brand's colour.
    const channels = <(String, String, Widget, Color)>[
      (
        'facebook',
        'Facebook',
        FaIcon(FontAwesomeIcons.facebook),
        Color(0xFF1877F2),
      ),
      (
        'messenger',
        'Messenger',
        FaIcon(FontAwesomeIcons.facebookMessenger),
        Color(0xFF0084FF),
      ),
      (
        'whatsapp',
        'WhatsApp',
        FaIcon(FontAwesomeIcons.whatsapp),
        Color(0xFF25D366),
      ),
      ('x', 'Twitter', FaIcon(FontAwesomeIcons.xTwitter), Color(0xFF000000)),
      (
        'linkedin',
        'LinkedIn',
        FaIcon(FontAwesomeIcons.linkedin),
        Color(0xFF0A66C2),
      ),
      (
        'telegram',
        'Telegram',
        FaIcon(FontAwesomeIcons.telegram),
        Color(0xFF229ED9),
      ),
      ('email', 'Email', Icon(Icons.mail_outline_rounded), _teal),
      ('copy', 'Copy', Icon(Icons.link_rounded), _teal),
    ];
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
          const Text(
            'Share our Facebook page',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'Help grow the NidusJob community. Shared $shareCount '
            '${shareCount == 1 ? 'time' : 'times'} from NidusJob.',
            style: TextStyle(fontSize: 12, color: AppColors.grey600),
          ),
          const SizedBox(height: 12),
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
