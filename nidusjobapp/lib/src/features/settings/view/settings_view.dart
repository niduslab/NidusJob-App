import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/auth/view/login_view.dart';
import 'package:nidusjob_mobile/src/features/profile/provider/profile_provider.dart';
import 'package:nidusjob_mobile/src/features/profile/view/profile_view.dart';
import 'package:nidusjob_mobile/src/features/legal/view/privacy_policy_view.dart';
import 'package:nidusjob_mobile/src/features/legal/view/return_refund_policy_view.dart';
import 'package:nidusjob_mobile/src/features/legal/view/terms_view.dart';
import 'package:nidusjob_mobile/src/features/referrals/view/refer_earn_view.dart';
import 'package:nidusjob_mobile/src/features/settings/view/change_password_view.dart';
import 'package:nidusjob_mobile/src/features/notifications/view/notification_settings_view.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/subscription_view.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/billing_history_view.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/plans_view.dart';
import 'package:nidusjob_mobile/src/features/support/view/support_view.dart';
import 'package:nidusjob_mobile/src/features/verification/view/verification_view.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/verified_badge.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';

// Backend delete-account API isn't officially ready yet. While false, the
// tile shows "Coming soon". Flip to true once backend confirms
// DELETE /auth/profile/ — must be true before Play Store release.
const _kAccountDeletionEnabled = false;

class SettingsView extends ConsumerWidget {
  const SettingsView({super.key});

  static const routePath = '/settings';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).whenOrNull(data: (u) => u);
    final profile = ref.watch(profileProvider).asData?.value;
    final name = user?.name ?? '';
    final email = user?.email ?? '';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'U';
    final imageUrl = profile?.profileImage;

    Widget initialLetter() => Center(
          child: Text(
            initial,
            style: AppText.title.copyWith(color: AppColors.brand950),
          ),
        );

    return Scaffold(
      backgroundColor: AppColors.canvas,
      extendBody: true,
      appBar: const AppHeader(
        title: 'Settings',
        showBackButton: false,
        showBell: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.s16, AppSpacing.s16, AppSpacing.s16, 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Account card ──
            AppCard(
              onTap: () => context.push(ProfileView.routePath),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: AppColors.sunken,
                      shape: BoxShape.circle,
                    ),
                    child: ClipOval(
                      child: imageUrl != null
                          ? Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => initialLetter(),
                            )
                          : initialLetter(),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                name.isNotEmpty ? name : 'My account',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.subtitle,
                              ),
                            ),
                            if (profile?.isVerified == true) ...[
                              const SizedBox(width: AppSpacing.s4),
                              const VerifiedBadge(),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.label.copyWith(
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Card opens Profile — same affordance as the rows below.
                  const Icon(Icons.chevron_right_rounded,
                      size: 20, color: AppColors.muted),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s24),
            const _SectionLabel('Profile'),
            _Group(children: [
              _SettingsTile(
                icon: Icons.verified_outlined,
                label: 'Profile verification',
                onTap: () => context.push(VerificationView.routePath),
              ),
              _SettingsTile(
                icon: Icons.card_giftcard_rounded,
                label: 'Refer & Earn',
                onTap: () => context.push(ReferEarnView.routePath),
              ),
            ]),
            const SizedBox(height: AppSpacing.s24),
            const _SectionLabel('Preferences'),
            _Group(children: [
              _SettingsTile(
                icon: Icons.notifications_outlined,
                label: 'Notification settings',
                onTap: () => context.push(NotificationSettingsView.routePath),
              ),
            ]),
            const SizedBox(height: AppSpacing.s24),
            const _SectionLabel('Security'),
            _Group(children: [
              _SettingsTile(
                icon: Icons.lock_outline_rounded,
                label: 'Change password',
                onTap: () => context.push(ChangePasswordView.routePath),
              ),
            ]),
            const SizedBox(height: AppSpacing.s24),
            const _SectionLabel('Subscription'),
            _Group(children: [
              _SettingsTile(
                icon: Icons.star_outline_rounded,
                label: 'Plans & upgrade',
                onTap: () => context.push(PlansView.routePath),
              ),
              _SettingsTile(
                icon: Icons.workspace_premium_outlined,
                label: 'My subscription',
                onTap: () => context.push(SubscriptionView.routePath),
              ),
              _SettingsTile(
                icon: Icons.receipt_long_outlined,
                label: 'Billing history',
                onTap: () => context.push(BillingHistoryView.routePath),
              ),
            ]),
            const SizedBox(height: AppSpacing.s24),
            const _SectionLabel('Support'),
            _Group(children: [
              _SettingsTile(
                icon: Icons.support_agent_rounded,
                label: 'Help & support',
                onTap: () => context.push(SupportView.routePath),
              ),
            ]),
            const SizedBox(height: AppSpacing.s24),
            const _SectionLabel('Legal'),
            _Group(children: [
              _SettingsTile(
                icon: Icons.description_outlined,
                label: 'Terms of service',
                onTap: () => context.push(TermsView.routePath),
              ),
              _SettingsTile(
                icon: Icons.privacy_tip_outlined,
                label: 'Privacy policy',
                onTap: () => context.push(PrivacyPolicyView.routePath),
              ),
              _SettingsTile(
                icon: Icons.assignment_return_outlined,
                label: 'Return & refund policy',
                onTap: () => context.push(ReturnRefundPolicyView.routePath),
              ),
            ]),
            const SizedBox(height: AppSpacing.s24),
            const _SectionLabel('Account'),
            _Group(children: [
              _SettingsTile(
                icon: Icons.logout_rounded,
                label: 'Sign out',
                destructive: true,
                onTap: () => _confirmLogout(context, ref),
              ),
              _SettingsTile(
                icon: Icons.delete_forever_outlined,
                label: 'Delete account',
                destructive: true,
                onTap: () => showDialog(
                  context: context,
                  builder: (_) => _kAccountDeletionEnabled
                      ? const _DeleteAccountDialog()
                      : const _DeleteAccountComingSoonDialog(),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  void _confirmLogout(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('You will be returned to the login screen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            style: TextButton.styleFrom(foregroundColor: AppColors.title),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(authProvider.notifier).logout();
              if (context.mounted) context.go(LoginView.routePath);
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.errorText),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
  }
}

class _DeleteAccountComingSoonDialog extends StatelessWidget {
  const _DeleteAccountComingSoonDialog();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Coming soon'),
      content: const Text(
        'Deleting your account from the app will be available in an '
        'upcoming update.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('OK'),
        ),
      ],
    );
  }
}

/// Requires the password (backend needs it) and typing DELETE so the account
/// can't be removed by an accidental tap.
class _DeleteAccountDialog extends ConsumerStatefulWidget {
  const _DeleteAccountDialog();

  @override
  ConsumerState<_DeleteAccountDialog> createState() =>
      _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends ConsumerState<_DeleteAccountDialog> {
  static const _confirmWord = 'DELETE';
  final _ctrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _deleting = false;
  bool _obscure = true;

  @override
  void dispose() {
    _ctrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    setState(() => _deleting = true);
    final error = await ref
        .read(authProvider.notifier)
        .deleteAccount(password: _passwordCtrl.text);
    if (!mounted) return;
    if (error != null) {
      setState(() => _deleting = false);
      context.showErrorSnackBar(error);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    Navigator.pop(context);
    router.go(LoginView.routePath);
    messenger.showSuccessSnackBar('Your account has been deleted.');
  }

  InputDecoration _dec(String hint, {Widget? suffix}) => InputDecoration(
        isDense: true,
        hintText: hint,
        hintStyle: AppText.body.copyWith(color: AppColors.subtle),
        suffixIcon: suffix,
        enabledBorder: const OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(color: AppColors.borderStrong),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(color: AppColors.brand600, width: 1.5),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final canDelete = !_deleting &&
        _passwordCtrl.text.isNotEmpty &&
        _ctrl.text.trim() == _confirmWord;
    final fieldLabel = AppText.label.copyWith(
      color: AppColors.title,
      fontWeight: FontWeight.w600,
    );
    return AlertDialog(
      // Two text fields + keyboard can overflow small screens.
      scrollable: true,
      title: const Text('Delete account?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'This permanently deletes your account, profile, resumes, '
            'applications and messages. This cannot be undone.\n\n'
            'Active subscriptions are not refunded.',
          ),
          const SizedBox(height: AppSpacing.s16),
          Text('Password', style: fieldLabel),
          const SizedBox(height: AppSpacing.s8),
          TextField(
            controller: _passwordCtrl,
            enabled: !_deleting,
            obscureText: _obscure,
            autocorrect: false,
            enableSuggestions: false,
            onChanged: (_) => setState(() {}),
            decoration: _dec(
              'Enter your password',
              suffix: IconButton(
                tooltip: _obscure ? 'Show password' : 'Hide password',
                icon: Icon(
                  _obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                  color: AppColors.muted,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
          Text('Type $_confirmWord to confirm', style: fieldLabel),
          const SizedBox(height: AppSpacing.s8),
          TextField(
            controller: _ctrl,
            enabled: !_deleting,
            autocorrect: false,
            textCapitalization: TextCapitalization.characters,
            onChanged: (_) => setState(() {}),
            decoration: _dec(_confirmWord),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _deleting ? null : () => Navigator.pop(context),
          style: TextButton.styleFrom(foregroundColor: AppColors.title),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: canDelete ? _delete : null,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.errorText,
            disabledForegroundColor: AppColors.subtle,
          ),
          child: _deleting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: AppColors.errorText),
                )
              : const Text('Delete'),
        ),
      ],
    );
  }
}

/// Tiny uppercase eyebrow above a group (`micro`, the one place for caps).
class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: AppSpacing.s4, bottom: AppSpacing.s8),
      child: Text(
        text.toUpperCase(),
        style: AppText.micro.copyWith(letterSpacing: 0.6),
      ),
    );
  }
}

/// One settings group: a card with its rows separated by inset dividers.
class _Group extends StatelessWidget {
  final List<Widget> children;
  const _Group({required this.children});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, c) in children.indexed) ...[
            if (i > 0) const Divider(height: 1, indent: _kTileIndent),
            c,
          ],
        ],
      ),
    );
  }
}

/// Row text start inside a group (padding + 40px tile + gap).
const double _kTileIndent = AppSpacing.s16 + 40 + AppSpacing.s16;

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;

  const _SettingsTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: destructive
          ? AppIconTile(icon,
              color: AppColors.errorText, background: AppColors.errorSoft)
          : AppIconTile(icon),
      title: Text(
        label,
        style: AppText.body.copyWith(
          color: destructive ? AppColors.errorText : AppColors.title,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: destructive
          ? null
          : const Icon(Icons.chevron_right_rounded,
              size: 20, color: AppColors.muted),
      contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16, vertical: 2),
    );
  }
}
