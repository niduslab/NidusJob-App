import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:go_router/go_router.dart';

const _kChannelId = 'talker_debug';
const _kChannelName = 'Debug Logs';
const _kNotificationId = 9999;

/// Persistent (ongoing) notification that opens the Talker log screen.
/// Debug builds only — replaces the old always-on-screen floating bubble.
class TalkerNotification {
  TalkerNotification._();

  static final _plugin = FlutterLocalNotificationsPlugin();
  static GlobalKey<NavigatorState>? _navigatorKey;

  static Future<void> initialize(GlobalKey<NavigatorState> navigatorKey) async {
    // Android only: iOS has no ongoing notifications, and showing one before
    // notification permission is granted throws and blocks app startup.
    if (!kDebugMode || defaultTargetPlatform != TargetPlatform.android) return;
    _navigatorKey = navigatorKey;

    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        if (response.payload == 'open_talker') _openLogs();
      },
    );

    const channel = AndroidNotificationChannel(
      _kChannelId,
      _kChannelName,
      description: 'Persistent shortcut to open Talker logs (debug builds only)',
      importance: Importance.low,
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    await _show();
  }

  static Future<void> _show() async {
    await _plugin.show(
      _kNotificationId,
      'Talker',
      'Tap to view app logs',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _kChannelId,
          _kChannelName,
          importance: Importance.low,
          priority: Priority.low,
          ongoing: true,
          autoCancel: false,
          showWhen: false,
          onlyAlertOnce: true,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: false,
          presentBadge: false,
          presentSound: false,
        ),
      ),
      payload: 'open_talker',
    );
  }

  static void _openLogs() {
    final context = _navigatorKey?.currentContext;
    if (context == null) return;
    GoRouter.of(context).push('/debug/logs');
  }
}
