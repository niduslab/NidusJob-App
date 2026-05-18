import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';

/// Standard app-wide header used on every screen except the home/feed page.
///
/// Implements [PreferredSizeWidget] so it can drop into `Scaffold.appBar`.
class AppHeader extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final bool showBackButton;
  final VoidCallback? onBack;
  final bool showBell;
  final VoidCallback? onBell;
  final List<Widget> actions;
  final Widget? leading;

  const AppHeader({
    super.key,
    required this.title,
    this.showBackButton = true,
    this.onBack,
    this.showBell = true,
    this.onBell,
    this.actions = const [],
    this.leading,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  void _defaultBellTap(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Notifications coming soon'),
        backgroundColor: AppColors.primaryDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.white,
      leading: leading ??
          (showBackButton
              ? IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded,
                      size: 20, color: AppColors.black87),
                  onPressed: onBack ??
                      () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/');
                        }
                      },
                )
              : null),
      titleSpacing: showBackButton || leading != null ? 0 : 16,
      title: Text(
        title,
        style: const TextStyle(
          color: AppColors.black87,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      actions: [
        ...actions,
        if (showBell)
          IconButton(
            icon: const Icon(Icons.notifications_none_rounded,
                size: 22, color: AppColors.black87),
            onPressed: onBell ?? () => _defaultBellTap(context),
          ),
        const SizedBox(width: 4),
      ],
    );
  }
}
