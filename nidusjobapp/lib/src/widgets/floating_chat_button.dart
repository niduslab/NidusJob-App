import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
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

/// True while a sheet, dialog, menu or a page pushed outside go_router (the
/// profile edit forms, CV review) is on top. The floating chat button and
/// Nijo hide then, so they never sit over a sheet or a form's own buttons.
class _PagelessRouteOnTopNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  void update(bool value) {
    if (state != value) state = value;
  }
}

final pagelessRouteOnTopProvider =
    NotifierProvider<_PagelessRouteOnTopNotifier, bool>(
        _PagelessRouteOnTopNotifier.new);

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

/// Chat bubble shown over pushed screens (outside the tab shell). Same as
/// the bottom bar's chat button: `brand950` circle, `mint200` icon, float
/// shadow, `error` count badge.
class FloatingChatButton extends ConsumerWidget {
  final VoidCallback? onTap;
  const FloatingChatButton({super.key, this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(chatUnreadProvider);
    return Semantics(
      button: true,
      label: unread > 0 ? 'Messages, $unread unread' : 'Messages',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap ?? () => openChat(context),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: AppColors.brand950,
                shape: BoxShape.circle,
                boxShadow: AppShadows.float,
              ),
              child: const Icon(
                Icons.chat_bubble_rounded,
                color: AppColors.mint200,
                size: 24,
              ),
            ),
            if (unread > 0)
              Positioned(
                top: -2,
                right: -2,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  constraints:
                      const BoxConstraints(minWidth: 20, minHeight: 20),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    borderRadius: AppRadius.fullAll,
                    border: Border.all(color: AppColors.surface, width: 2),
                  ),
                  child: Text(
                    unread > 9 ? '9+' : '$unread',
                    style: AppText.micro.copyWith(
                      color: AppColors.surface,
                      fontWeight: FontWeight.w700,
                      height: 1,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  static void openChat(BuildContext context) {
    context.push(MessagesView.routePath);
  }
}
