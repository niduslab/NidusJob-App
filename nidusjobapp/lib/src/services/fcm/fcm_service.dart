import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/features/messaging/model/conversation_model.dart';
import 'package:nidusjob_mobile/src/features/messaging/provider/messaging_provider.dart';
import 'package:nidusjob_mobile/src/features/messaging/view/chat_thread_view.dart';
import 'package:nidusjob_mobile/src/features/messaging/view/messages_view.dart';
import 'package:nidusjob_mobile/src/services/fcm/notification_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

const _kChannelId = 'default';
const _kChannelName = 'NidusJob Notifications';
const _kChannelDesc = 'Job updates, messages, and alerts from NidusJob';

/// Registers the FCM token with the Django backend.
/// Called from main() before runApp() and on token refresh.
Future<void> registerFcmToken(String token, Dio dio) async {
  try {
    final info = await PackageInfo.fromPlatform();
    await dio.post(
      '/push/devices/register/',
      data: {
        'token': token,
        'platform':
            defaultTargetPlatform == TargetPlatform.android ? 'android' : 'ios',
        'app_version': info.version,
        'build_number': int.tryParse(info.buildNumber),
      },
    );
  } catch (_) {
    // Non-fatal — user still receives notifications next app open.
  }
}

/// Tells the backend to stop sending pushes to this device.
Future<void> unregisterFcmToken(String token, Dio dio) async {
  try {
    await dio.post('/push/devices/unregister/', data: {'token': token});
  } catch (_) {
    // Non-fatal — the local token is deleted anyway (see FcmService.unregister).
  }
}

class FcmService {
  FcmService._();

  /// Call on sign-out / account deletion, BEFORE the session cookies are
  /// cleared (the unregister call needs auth). Without this, a phone that
  /// signed out kept receiving the previous user's notifications.
  ///
  /// Also deletes the token locally so it dies even if the backend call
  /// fails; the next login registers a fresh one. Capped at ~5 s so it never
  /// holds up sign-out.
  static Future<void> unregister(Dio dio) async {
    if (!isAvailable) return;
    try {
      await () async {
        final token = await FirebaseMessaging.instance.getToken();
        if (token != null) await unregisterFcmToken(token, dio);
        await FirebaseMessaging.instance.deleteToken();
      }()
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      // Offline / timeout — sign-out continues regardless.
    }
  }

  static final _localNotifications = FlutterLocalNotificationsPlugin();
  static GlobalKey<NavigatorState>? _navigatorKey;
  static bool isAvailable = false;

  /// Re-registers the current FCM token with the backend.
  /// Call after a successful login so the token is stored against the user.
  static Future<void> reRegisterToken(Dio dio) async {
    if (!isAvailable) return;
    final token = await FirebaseMessaging.instance.getToken();
    if (token != null) await registerFcmToken(token, dio);
  }

  /// Call once from [main] after Firebase.initializeApp().
  static Future<void> initialize({
    required GlobalKey<NavigatorState> navigatorKey,
    required Dio dio,
  }) async {
    _navigatorKey = navigatorKey;

    await _setupLocalNotifications();
    await _requestPermissions();
    await _setupTokenHandling(dio);
    _setupMessageHandlers();
    isAvailable = true;
  }

  // ── Local notifications ────────────────────────────────────────────────

  static Future<void> _setupLocalNotifications() async {
    const androidInit =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _localNotifications.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
      onDidReceiveNotificationResponse: _onLocalNotificationTap,
    );

    // Create the notification channel so Android 8+ shows our notifications.
    const channel = AndroidNotificationChannel(
      _kChannelId,
      _kChannelName,
      description: _kChannelDesc,
      importance: Importance.high,
    );
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  static void _onLocalNotificationTap(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null) return;
    try {
      final data = jsonDecode(payload) as Map<String, dynamic>;
      _navigate(data);
    } catch (_) {}
  }

  // ── Permissions ────────────────────────────────────────────────────────

  static Future<void> _requestPermissions() async {
    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    // Show notifications while the app is in the foreground on iOS.
    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  // ── Token handling ─────────────────────────────────────────────────────

  static Future<void> _setupTokenHandling(Dio dio) async {
    final token = await FirebaseMessaging.instance.getToken();
    if (token != null) await registerFcmToken(token, dio);
    FirebaseMessaging.instance.onTokenRefresh
        .listen((t) => registerFcmToken(t, dio));
  }

  // ── Message handlers ───────────────────────────────────────────────────

  static void _setupMessageHandlers() {
    // App is in the foreground: FCM does NOT auto-display on Android.
    // Show a local notification so the user still sees it.
    FirebaseMessaging.onMessage.listen(_showLocalNotification);

    // User tapped a notification while the app was in the background.
    FirebaseMessaging.onMessageOpenedApp
        .listen((msg) => _navigate(msg.data));
  }

  /// Call after the first frame in [Applications.initState] to handle the
  /// case where the app was launched from a terminated state via a tap.
  static Future<void> handleInitialMessage() async {
    if (!isAvailable) return;
    final message = await FirebaseMessaging.instance.getInitialMessage();
    if (message == null) return;
    // Brief delay so GoRouter is ready to accept pushes.
    await Future.delayed(const Duration(milliseconds: 600));
    _navigate(message.data);
  }

  // ── Helpers ────────────────────────────────────────────────────────────

  static void _navigate(Map<String, dynamic> data) {
    final context = _navigatorKey?.currentContext;
    if (context == null) return;

    // Chat message FCM: deep-link directly to the conversation thread if we
    // can find the ConversationModel; otherwise fall back to the messages list.
    if (data['type'] == 'chat_message') {
      final senderId = int.tryParse(data['sender_id']?.toString() ?? '');
      if (senderId != null) {
        try {
          final container = ProviderScope.containerOf(context);
          final conversations = container
              .read(conversationsProvider)
              .whenOrNull(data: (list) => list);
          ConversationModel? conv;
          if (conversations != null) {
            conv = conversations.firstWhere(
              (c) => c.userId == senderId,
              orElse: () => throw StateError('not found'),
            );
          }
          if (conv != null) {
            GoRouter.of(context)
                .push(ChatThreadView.routePath, extra: conv);
            return;
          }
        } catch (_) {}
      }
      GoRouter.of(context).push(MessagesView.routePath);
      return;
    }

    final route = NotificationRouter.routeFor(data);
    GoRouter.of(context).push(route);
  }

  /// Shows a local notification for foreground FCM messages.
  /// Also called from the top-level background handler for data-only messages.
  static Future<void> showLocalNotification(RemoteMessage message) =>
      _showLocalNotification(message);

  static Future<void> _showLocalNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;

    await _localNotifications.show(
      message.hashCode,
      notification.title ?? 'NidusJob',
      notification.body ?? '',
      NotificationDetails(
        android: const AndroidNotificationDetails(
          _kChannelId,
          _kChannelName,
          channelDescription: _kChannelDesc,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }
}
