import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/app.dart';
import 'package:nidusjob_mobile/src/const/endpoints.dart';
import 'package:nidusjob_mobile/src/network/auth_interceptor.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/services/analytics/meta_events.dart';
import 'package:nidusjob_mobile/src/services/rating/rating_prompt.dart';
import 'package:nidusjob_mobile/src/utils/router.dart';
import 'package:nidusjob_mobile/src/utils/talker.dart';
import 'package:nidusjob_mobile/src/utils/talker_notification.dart';
import 'package:path_provider/path_provider.dart';
import 'package:talker_dio_logger/talker_dio_logger.dart';
import 'package:talker_riverpod_logger/talker_riverpod_logger.dart';

import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:nidusjob_mobile/firebase_options.dart';
import 'package:nidusjob_mobile/src/services/fcm/fcm_service.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  debugPrint('[FCM-BG] received — notification=${message.notification?.title}, data=${message.data}');

  // If message has no notification block the OS won't show anything.
  // Display manually from this background isolate.
  if (message.notification == null) {
    final plugin = FlutterLocalNotificationsPlugin();
    await plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ));
    await plugin.show(
      message.hashCode,
      message.data['title'] as String? ?? 'NidusJob',
      message.data['body'] as String? ?? '',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'default',
          'NidusJob Notifications',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load();

  final navigatorKey = GlobalKey<NavigatorState>();

  // ── Firebase / FCM ────────────────────────────────────────────────────
  bool firebaseAvailable = false;
  try {
    await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform);
    FirebaseMessaging.onBackgroundMessage(
        _firebaseMessagingBackgroundHandler);
    firebaseAvailable = true;
  } catch (e) {
    if (kDebugMode) debugPrint('[FCM] Firebase init failed: $e');
  }

  // ── Crash reports (Crashlytics) ───────────────────────────────────────
  // Every crash on a user's phone is reported, however few users there
  // are (Play's vitals stay empty until there are hundreds a day). Debug
  // builds send nothing, so the dashboard only shows real users.
  if (firebaseAvailable) {
    final crashlytics = FirebaseCrashlytics.instance;
    await crashlytics.setCrashlyticsCollectionEnabled(!kDebugMode);
    // Errors inside Flutter (build, layout, paint, gestures).
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      crashlytics.recordFlutterFatalError(details);
    };
    // Everything else that nobody caught (async code, plugins).
    PlatformDispatcher.instance.onError = (error, stack) {
      crashlytics.recordError(error, stack, fatal: true);
      return true;
    };
  }
  // ─────────────────────────────────────────────────────────────────────

  // ── Cookie jar & Dio ──────────────────────────────────────────────────
  final appDocDir = await getApplicationDocumentsDirectory();
  final cookieJar = PersistCookieJar(
    storage: FileStorage('${appDocDir.path}/.cookies/'),
  );

  final dio = Dio(
    BaseOptions(
      baseUrl: Endpoints.baseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      headers: const {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );
  dio.interceptors.add(CookieManager(cookieJar));

  // Container is created before runApp so AuthInterceptor can read providers
  // (e.g. authProvider.notifier.logout()) before the widget tree exists.
  final container = ProviderContainer(
    observers: kDebugMode
        ? [
            TalkerRiverpodObserver(
              talker: talker,
              settings: const TalkerRiverpodLoggerSettings(
                printStateFullData: false,
              ),
            ),
          ]
        : [],
    overrides: [
      dioProvider.overrideWithValue(dio),
      cookieJarProvider.overrideWithValue(cookieJar),
      navigatorKeyProvider.overrideWithValue(navigatorKey),
    ],
  );

  dio.interceptors.add(AuthInterceptor(dio: dio, container: container));

  if (firebaseAvailable) {
    await FcmService.initialize(navigatorKey: navigatorKey, dio: dio);
  }

  if (kDebugMode) {
    await TalkerNotification.initialize(navigatorKey);
  }

  if (kDebugMode) {
    dio.interceptors.add(
      TalkerDioLogger(
        talker: talker,
        settings: const TalkerDioLoggerSettings(
          printRequestHeaders: false,
          printResponseHeaders: false,
        ),
      ),
    );
  }

  // Remembers the first open (the rating prompt waits a couple of days).
  unawaited(RatingPrompt.markFirstOpen());

  // Ad measurement (Meta). Asks iOS for tracking permission; never blocks start-up.
  unawaited(MetaEvents.init());

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const Applications(),
    ),
  );
}
