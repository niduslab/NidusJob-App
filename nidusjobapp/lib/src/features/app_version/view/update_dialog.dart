import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:url_launcher/url_launcher.dart';

/// Shown on top of whatever screen the splash gate navigated to (login/home),
/// via the app's root navigator key — a force-update has to catch logged-out
/// users on stale builds too, not just the splash screen itself.
Future<void> showUpdateDialog(
  BuildContext context, {
  required bool dismissible,
  required String message,
  required String storeUrl,
}) {
  return showDialog(
    context: context,
    barrierDismissible: dismissible,
    builder: (_) => PopScope(
      canPop: dismissible,
      child: AlertDialog(
        title: Text(dismissible ? 'Update available' : 'Update required'),
        content: Text(message),
        actions: [
          if (dismissible)
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Later'),
            ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: storeUrl.isEmpty
                ? null
                : () => launchUrl(
                      Uri.parse(storeUrl),
                      mode: LaunchMode.externalApplication,
                    ),
            child: const Text('Update'),
          ),
        ],
      ),
    ),
  );
}
