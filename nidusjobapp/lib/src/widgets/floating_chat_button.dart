import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';

/// Set to true on pages that place their own chat button (e.g., job detail).
/// The global bubble in MaterialApp.builder watches this and hides itself.
class _SuppressChatNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  void suppress() => state = true;
  void show() => state = false;
}

final suppressGlobalChatProvider =
    NotifierProvider<_SuppressChatNotifier, bool>(_SuppressChatNotifier.new);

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

class FloatingChatButton extends StatelessWidget {
  final VoidCallback? onTap;
  const FloatingChatButton({super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap ?? () => openChat(context),
      child: Container(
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
    );
  }

  static void openChat(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Chat feature coming soon'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
