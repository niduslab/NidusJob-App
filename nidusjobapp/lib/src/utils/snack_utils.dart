import 'dart:io' show Platform;

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';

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

/// Toast card (design system: Toast). `surface` card, 1px `border`,
/// `shadow-float`, status icon in a soft circle, one or two lines of text,
/// optional text-button action, close ×, and a thin time-left line.
/// No coloured edge.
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
    // (icon colour, soft circle fill, icon)
    final (Color mark, Color soft, IconData? icon) = switch (kind) {
      SnackKind.success => (AppColors.success, AppColors.mint50, Icons.check_rounded),
      SnackKind.error => (AppColors.error, AppColors.errorSoft, Icons.priority_high_rounded),
      SnackKind.info => (AppColors.brand600, AppColors.brand50, Icons.info_outline_rounded),
      SnackKind.loading => (AppColors.brand600, AppColors.brand50, null),
      SnackKind.notification => (
        AppColors.brand950,
        AppColors.brand50,
        Icons.notifications_active_rounded,
      ),
    };
    final titleStyle = AppText.label.copyWith(
      color: AppColors.title,
      fontWeight: FontWeight.w600,
    );

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.float,
      ),
      child: ClipRRect(
        borderRadius: AppRadius.mdAll,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(color: soft, shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: icon != null
                        ? Icon(icon, size: 18, color: mark)
                        : SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: mark,
                            ),
                          ),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: title == null
                        ? Text(message,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: titleStyle)
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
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
                                  style: AppText.caption,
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
                        foregroundColor: AppColors.brand700,
                        visualDensity: VisualDensity.compact,
                        minimumSize: const Size(48, 36),
                      ),
                      child: Text(action!.label),
                    ),
                  IconButton(
                    onPressed: onClose,
                    tooltip: 'Close',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            // Time-left line (not for loading — that one waits for the job).
            if (kind != SnackKind.loading)
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 1, end: 0),
                duration: duration,
                builder: (_, v, _) => Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: v,
                    child: Container(
                      height: 2,
                      color: mark.withValues(alpha: 0.35),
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
