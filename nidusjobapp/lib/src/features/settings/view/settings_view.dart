import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/auth/view/login_view.dart';
import 'package:nidusjob_mobile/src/features/profile/provider/profile_provider.dart';
import 'package:nidusjob_mobile/src/features/profile/view/profile_view.dart';
import 'package:nidusjob_mobile/src/features/legal/view/privacy_policy_view.dart';
import 'package:nidusjob_mobile/src/features/legal/view/return_refund_policy_view.dart';
import 'package:nidusjob_mobile/src/features/legal/view/terms_view.dart';
import 'package:nidusjob_mobile/src/features/settings/view/change_password_view.dart';
import 'package:nidusjob_mobile/src/features/notifications/view/notification_settings_view.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/subscription_view.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/billing_history_view.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/plans_view.dart';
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

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      extendBody: true,
      appBar: const AppHeader(
        title: 'Settings',
        showBackButton: false,
        showBell: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Account card ──
            GestureDetector(
              onTap: () => context.push(ProfileView.routePath),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: ClipOval(
                        child: imageUrl != null
                            ? Image.network(
                                imageUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Center(
                                  child: Text(
                                    initial,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              )
                            : Center(
                                child: Text(
                                  initial,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name.isNotEmpty ? name : 'My Account',
                            style: const TextStyle(
                              color: AppColors.black87,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            email,
                            style: TextStyle(
                              color: AppColors.grey600,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SectionLabel('Preferences'),
                _SettingsTile(
                  icon: Icons.notifications_outlined,
                  label: 'Notification Settings',
                  onTap: () =>
                      context.push(NotificationSettingsView.routePath),
                ),
                const SizedBox(height: 24),
                _SectionLabel('Security'),
                _SettingsTile(
                  icon: Icons.lock_outline_rounded,
                  label: 'Change Password',
                  onTap: () => context.push(ChangePasswordView.routePath),
                ),
                const SizedBox(height: 24),
                _SectionLabel('Subscription'),
                _SettingsTile(
                  icon: Icons.star_rounded,
                  label: 'Plans & Upgrade',
                  onTap: () => context.push(PlansView.routePath),
                  iconGradient: const LinearGradient(
                    colors: [
                      AppColors.boostedGold1,
                      AppColors.boostedGold3,
                      AppColors.boostedGold2,
                    ],
                    begin: Alignment.bottomLeft,
                    end: Alignment.topRight,
                  ),
                ),
                _SettingsTile(
                  icon: Icons.workspace_premium_outlined,
                  label: 'My Subscription',
                  onTap: () => context.push(SubscriptionView.routePath),
                ),
                _SettingsTile(
                  icon: Icons.receipt_long_outlined,
                  label: 'Billing History',
                  onTap: () => context.push(BillingHistoryView.routePath),
                ),
                const SizedBox(height: 24),
                _SectionLabel('Legal'),
                _SettingsTile(
                  icon: Icons.description_outlined,
                  label: 'Terms of Service',
                  onTap: () => context.push(TermsView.routePath),
                ),
                _SettingsTile(
                  icon: Icons.privacy_tip_outlined,
                  label: 'Privacy Policy',
                  onTap: () => context.push(PrivacyPolicyView.routePath),
                ),
                _SettingsTile(
                  icon: Icons.assignment_return_outlined,
                  label: 'Return & Refund Policy',
                  onTap: () =>
                      context.push(ReturnRefundPolicyView.routePath),
                ),
                const SizedBox(height: 24),
                _SectionLabel('Account'),
                _SettingsTile(
                  icon: Icons.logout_rounded,
                  label: 'Sign Out',
                  labelColor: Colors.red.shade600,
                  iconColor: Colors.red.shade400,
                  onTap: () => _confirmLogout(context, ref),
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Sign out?',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('You will be returned to the login screen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel',
                style: TextStyle(color: AppColors.grey600)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(authProvider.notifier).logout();
              if (context.mounted) context.go(LoginView.routePath);
            },
            child: Text('Sign Out',
                style: TextStyle(
                    color: Colors.red.shade600,
                    fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.grey500,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? iconColor;
  final Color? labelColor;
  final Gradient? iconGradient;

  const _SettingsTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor,
    this.labelColor,
    this.iconGradient,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = iconGradient != null
        ? AppColors.boostedGold1.withValues(alpha: 0.12)
        : (iconColor ?? AppColors.primary).withValues(alpha: 0.1);

    Widget iconWidget = Icon(icon, size: 18, color: iconColor ?? AppColors.primary);
    if (iconGradient != null) {
      iconWidget = ShaderMask(
        shaderCallback: (bounds) => iconGradient!.createShader(bounds),
        blendMode: BlendMode.srcIn,
        child: Icon(icon, size: 18, color: Colors.white),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(8),
          ),
          child: iconWidget,
        ),
        title: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: labelColor ?? AppColors.black87,
          ),
        ),
        trailing: Icon(Icons.chevron_right_rounded,
            size: 20, color: AppColors.grey400),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
