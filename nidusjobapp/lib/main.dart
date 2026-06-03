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
import 'package:nidusjob_mobile/src/utils/router.dart';
import 'package:nidusjob_mobile/src/features/subscription/service/revenuecat_service.dart';
import 'package:nidusjob_mobile/src/utils/talker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:talker_dio_logger/talker_dio_logger.dart';
import 'package:talker_riverpod_logger/talker_riverpod_logger.dart';

// ─── FCM / Firebase imports (kept but not called until Firebase is configured)
// To activate: un-comment the FCM block below and replace placeholder files:
//   android/app/google-services.json   (from Firebase Console)
//   ios/Runner/GoogleService-Info.plist (from Firebase Console)
//   lib/firebase_options.dart           (run: flutterfire configure)
// ignore: unused_import
import 'package:firebase_core/firebase_core.dart';
// ignore: unused_import
import 'package:firebase_messaging/firebase_messaging.dart';
// ignore: unused_import
import 'package:nidusjob_mobile/firebase_options.dart';
// ignore: unused_import
import 'package:nidusjob_mobile/src/services/fcm/fcm_service.dart';

// Required top-level signature for the background handler (kept dormant).
// ignore: unused_element
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load();
  await RevenueCatService.initialize();

  // ── [FCM disabled — placeholder config files not yet replaced] ──────────
  // Uncomment the block below after adding real google-services.json /
  // GoogleService-Info.plist and running `flutterfire configure`.
  //
  // final navigatorKey = GlobalKey<NavigatorState>();
  // bool firebaseAvailable = false;
  // try {
  //   await Firebase.initializeApp(
  //       options: DefaultFirebaseOptions.currentPlatform);
  //   FirebaseMessaging.onBackgroundMessage(
  //       _firebaseMessagingBackgroundHandler);
  //   firebaseAvailable = true;
  // } catch (e) {
  //   if (kDebugMode) debugPrint('[FCM] Firebase not configured: $e');
  // }
  // if (firebaseAvailable) {
  //   await FcmService.initialize(navigatorKey: navigatorKey, dio: dio);
  // }
  // ────────────────────────────────────────────────────────────────────────

  // Shared navigator key — still needed by GoRouter even without FCM.
  final navigatorKey = GlobalKey<NavigatorState>();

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

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const Applications(),
    ),
  );
}
