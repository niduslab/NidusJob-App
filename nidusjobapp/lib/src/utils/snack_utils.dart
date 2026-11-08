import 'dart:io' show Platform;

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';

/// One look for every snackbar in the app.
///
/// - success: short (2.5s) — the user already knows what they did.
/// - info:    4s.
/// - error:   5s — longer text, needs time to read.
/// - loading: stays until replaced (spinner, e.g. "Generating PDF…").
///
/// All are floating, have a leading icon and a close ×, and a new snackbar
/// replaces the current one instead of queueing behind it.
enum SnackKind { success, error, info, loading, notification }

extension AppSnackBars on BuildContext {
  void showSuccessSnackBar(String message, {SnackBarAction? action}) =>
      _show(message, SnackKind.success, action);

  void showErrorSnackBar(String message, {SnackBarAction? action}) =>
      _show(message, SnackKind.error, action);

  void showInfoSnackBar(String message, {SnackBarAction? action}) =>
      _show(message, SnackKind.info, action);

  void showLoadingSnackBar(String message) =>
      _show(message, SnackKind.loading, null);

  void hideSnackBar() {
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(this)?.hideCurrentSnackBar();
  }

  /// "Copied" confirmation. Skipped on Android 13+ — the system already shows
  /// its own clipboard popup there, so ours would be a duplicate.
  Future<void> showCopiedSnackBar([String message = 'Copied']) async {
    final messenger = ScaffoldMessenger.maybeOf(this);
    if (messenger == null) return;
    if (await _systemShowsCopyToast()) return;
    messenger.showSuccessSnackBar(message);
  }

  void _show(String message, SnackKind kind, SnackBarAction? action) {
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(this)?._show(message, kind, action);
  }
}

extension AppSnackBarsOnMessenger on ScaffoldMessengerState {
  void showSuccessSnackBar(String message, {SnackBarAction? action}) =>
      _show(message, SnackKind.success, action);

  void showErrorSnackBar(String message, {SnackBarAction? action}) =>
      _show(message, SnackKind.error, action);

  void showInfoSnackBar(String message, {SnackBarAction? action}) =>
      _show(message, SnackKind.info, action);

  void showLoadingSnackBar(String message) =>
      _show(message, SnackKind.loading, null);

  /// In-app preview of a push notification (title + one line of body).
  void showNotificationSnackBar(String title, String body) =>
      _show(body, SnackKind.notification, null, title: title);

  void _show(
    String message,
    SnackKind kind,
    SnackBarAction? action, {
    String? title,
  }) {
    final duration = switch (kind) {
      SnackKind.success => const Duration(milliseconds: 2500),
      SnackKind.error => const Duration(seconds: 5),
      SnackKind.info || SnackKind.notification => const Duration(seconds: 4),
      SnackKind.loading => const Duration(minutes: 1),
    };
    hideCurrentSnackBar();
    showSnackBar(
      SnackBar(
        // The SnackBar is only the transport (timing, swipe, safe area);
        // the visible card is [_ToastCard].
        content: _ToastCard(
          title: title,
          message: message,
          kind: kind,
          duration: duration,
          action: action,
          onClose: hideCurrentSnackBar,
        ),
        duration: duration,
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        dismissDirection: DismissDirection.horizontal,
      ),
    );
  }
}

/// Premium toast: white card, soft shadow, coloured edge + icon badge,
/// close ×, and a thin bar that shrinks while the toast is on screen.
class _ToastCard extends StatelessWidget {
  final String? title;
  final String message;
  final SnackKind kind;
  final Duration duration;
  final SnackBarAction? action;
  final VoidCallback onClose;

  const _ToastCard({
    this.title,
    required this.message,
    required this.kind,
    required this.duration,
    required this.action,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final (Color accent, Color tint, IconData? icon) = switch (kind) {
      SnackKind.success => (
        const Color(0xFF16A34A),
        const Color(0xFFDCFCE7),
        Icons.check_rounded,
      ),
      SnackKind.error => (
        const Color(0xFFDC2626),
        const Color(0xFFFEE2E2),
        Icons.priority_high_rounded,
      ),
      SnackKind.info => (
        const Color(0xFF2563EB),
        const Color(0xFFDBEAFE),
        Icons.info_outline_rounded,
      ),
      SnackKind.loading => (AppColors.primaryDark, AppColors.accentLight, null),
      SnackKind.notification => (
        const Color(0xFF0D9488),
        const Color(0xFFCCFBF1),
        Icons.notifications_active_rounded,
      ),
    };
    const titleStyle = TextStyle(
      color: Color(0xFF111827),
      fontSize: 14,
      height: 1.35,
      fontWeight: FontWeight.w600,
    );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDEFF2)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.10),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: 4, color: accent), // coloured edge
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
                      child: Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: tint,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: icon != null
                                ? Icon(icon, size: 18, color: accent)
                                : SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: accent,
                                    ),
                                  ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: title == null
                                ? Text(message, style: titleStyle)
                                : Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        title!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: titleStyle,
                                      ),
                                      if (message.isNotEmpty)
                                        Text(
                                          message,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Color(0xFF6B7280),
                                            fontSize: 12.5,
                                            height: 1.35,
                                          ),
                                        ),
                                    ],
                                  ),
                          ),
                          if (action != null)
                            TextButton(
                              onPressed: () {
                                action!.onPressed();
                                onClose();
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: accent,
                                visualDensity: VisualDensity.compact,
                              ),
                              child: Text(
                                action!.label,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          IconButton(
                            onPressed: onClose,
                            tooltip: 'Close',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: Color(0xFF9CA3AF),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Time-left bar (not for loading — that one waits for the job).
            if (kind != SnackKind.loading)
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 1, end: 0),
                duration: duration,
                builder: (_, v, _) => Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: v,
                    child: Container(
                      height: 3,
                      color: accent.withValues(alpha: 0.55),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

Future<int>? _androidSdk;

Future<bool> _systemShowsCopyToast() async {
  if (kIsWeb || !Platform.isAndroid) return false;
  _androidSdk ??= DeviceInfoPlugin().androidInfo
      .then((i) => i.version.sdkInt)
      .catchError((_) => 0);
  return (await _androidSdk!) >= 33; // Android 13 = API 33
}
