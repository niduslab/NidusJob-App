import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/messaging/provider/messaging_provider.dart';
import 'package:nidusjob_mobile/src/features/messaging/view/messages_view.dart';

/// Current visible route path. Updated by _CurrentRouteObserver after each
/// navigation completes (post-frame), so app.dart can show/hide the FAB
/// without rebuilding mid-navigation (which causes GoRouter assertion errors).
class _CurrentRouteNotifier extends Notifier<String> {
  @override
  String build() => '/splash';
  void update(String path) => state = path;
}

final currentRoutePathProvider =
    NotifierProvider<_CurrentRouteNotifier, String>(_CurrentRouteNotifier.new);

/// True once the user is authenticated. Updated by _RouterNotifier so that
/// the global chat bubble is never shown on auth screens — without watching
/// authProvider inside MaterialApp.router's builder (which breaks GoRouter).
class _IsLoggedInForChatNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  void setLoggedIn(bool value) => state = value;
}

final isLoggedInForChatProvider =
    NotifierProvider<_IsLoggedInForChatNotifier, bool>(
        _IsLoggedInForChatNotifier.new);

class FloatingChatButton extends ConsumerWidget {
  final VoidCallback? onTap;
  const FloatingChatButton({super.key, this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(chatUnreadProvider);
    return GestureDetector(
      onTap: onTap ?? () => openChat(context),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.primaryDark,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 20,
                  spreadRadius: 2,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(
              Icons.chat_bubble_outline_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          if (unread > 0)
            Positioned(
              top: -2,
              right: -2,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: AppColors.error,
                  shape: BoxShape.circle,
                ),
                constraints:
                    const BoxConstraints(minWidth: 18, minHeight: 18),
                child: Text(
                  unread > 9 ? '9+' : '$unread',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      ),
    );
  }

  static void openChat(BuildContext context) {
    context.push(MessagesView.routePath);
  }
}
