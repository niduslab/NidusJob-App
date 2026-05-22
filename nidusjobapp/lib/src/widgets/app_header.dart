import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/notifications/provider/notification_list_provider.dart';
import 'package:nidusjob_mobile/src/features/notifications/view/notifications_list_view.dart';

/// Standard app-wide header used on every screen except the home/feed page.
///
/// Implements [PreferredSizeWidget] so it can drop into `Scaffold.appBar`.
class AppHeader extends ConsumerWidget implements PreferredSizeWidget {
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(notificationUnreadProvider);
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
            padding: const EdgeInsets.symmetric(horizontal: 8),
            constraints: const BoxConstraints(),
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.notifications_none_rounded,
                    size: 26, color: AppColors.black87),
                if (unread > 0)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        shape: BoxShape.circle,
                        border:
                            Border.all(color: Colors.white, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
            onPressed: onBell ??
                () => context.push(NotificationsListView.routePath),
          ),
        const SizedBox(width: 4),
      ],
    );
  }
}
