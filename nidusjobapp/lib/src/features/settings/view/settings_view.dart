import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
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
import 'package:nidusjob_mobile/src/features/settings/view/account_action_view.dart';
import 'package:nidusjob_mobile/src/features/settings/view/change_password_view.dart';
import 'package:nidusjob_mobile/src/features/messaging/view/blocked_users_view.dart';
import 'package:nidusjob_mobile/src/features/notifications/view/notification_settings_view.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/subscription_view.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/billing_history_view.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/plans_view.dart';
import 'package:nidusjob_mobile/src/utils/platform_gate.dart';
import 'package:nidusjob_mobile/src/features/support/provider/support_provider.dart';
import 'package:nidusjob_mobile/src/features/support/view/support_view.dart';
import 'package:nidusjob_mobile/src/features/verification/view/verification_view.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/count_badge.dart';
import 'package:nidusjob_mobile/src/widgets/verified_badge.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';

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
          AppSpacing.s16,
          AppSpacing.s16,
          AppSpacing.s16,
          120,
        ),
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
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: AppColors.muted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s24),
            const _SectionLabel('Profile'),
            _Group(
              children: [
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
              ],
            ),
            const SizedBox(height: AppSpacing.s24),
            const _SectionLabel('Preferences'),
            _Group(
              children: [
                _SettingsTile(
                  icon: Icons.notifications_outlined,
                  label: 'Notification settings',
                  onTap: () => context.push(NotificationSettingsView.routePath),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s24),
            const _SectionLabel('Security'),
            _Group(
              children: [
                _SettingsTile(
                  icon: Icons.lock_outline_rounded,
                  label: 'Change password',
                  onTap: () => context.push(ChangePasswordView.routePath),
                ),
              ],
            ),
            if (paymentsEnabled) ...[
              const SizedBox(height: AppSpacing.s24),
              const _SectionLabel('Subscription'),
              _Group(
                children: [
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
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.s24),
            const _SectionLabel('Support'),
            _Group(
              children: [
                _SettingsTile(
                  icon: Icons.support_agent_rounded,
                  label: 'Help & support',
                  badge: ref.watch(supportUnreadProvider),
                  onTap: () => context.push(SupportView.routePath),
                ),
                _SettingsTile(
                  icon: Icons.block_rounded,
                  label: 'Blocked users',
                  onTap: () => context.push(BlockedUsersView.routePath),
                ),
                _SettingsTile(
                  icon: Icons.flag_outlined,
                  label: 'Report abuse: info@nidusjob.com',
                  onTap: () => launchUrl(
                    Uri(
                      scheme: 'mailto',
                      path: 'info@nidusjob.com',
                      query: 'subject=NidusJob abuse report',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s24),
            const _SectionLabel('Legal'),
            _Group(
              children: [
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
              ],
            ),
            const SizedBox(height: AppSpacing.s24),
            const _SectionLabel('Account'),
            _Group(
              children: [
                _SettingsTile(
                  icon: Icons.logout_rounded,
                  label: 'Sign out',
                  destructive: true,
                  onTap: () => _confirmLogout(context, ref),
                ),
                // Take a break (reversible) or leave — same as the web.
                _SettingsTile(
                  icon: Icons.bedtime_outlined,
                  label: 'Deactivate account',
                  onTap: () => context.push(
                    AccountActionView.location(AccountAction.deactivate),
                  ),
                ),
                _SettingsTile(
                  icon: Icons.delete_forever_outlined,
                  label: 'Delete account',
                  destructive: true,
                  onTap: () => context.push(
                    AccountActionView.location(AccountAction.delete),
                  ),
                ),
              ],
            ),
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

/// Tiny uppercase eyebrow above a group (`micro`, the one place for caps).
class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpacing.s4,
        bottom: AppSpacing.s8,
      ),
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

  /// Unread count shown before the chevron (support replies).
  final int badge;

  const _SettingsTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
    this.badge = 0,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: destructive
          ? AppIconTile(
              icon,
              color: AppColors.errorText,
              background: AppColors.errorSoft,
            )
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
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (badge > 0) ...[
                  Semantics(
                    label: badge == 1 ? '1 new reply' : '$badge new replies',
                    excludeSemantics: true,
                    child: CountBadge(badge),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                ],
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: AppColors.muted,
                ),
              ],
            ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s16,
        vertical: 2,
      ),
    );
  }
}
