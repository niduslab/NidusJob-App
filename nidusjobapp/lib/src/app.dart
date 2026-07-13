import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/notifications/provider/notification_list_provider.dart';
import 'package:nidusjob_mobile/src/provider/env_provider.dart';
// ignore: unused_import
import 'package:nidusjob_mobile/src/services/fcm/fcm_service.dart';
import 'package:nidusjob_mobile/src/services/websocket/ws_service.dart';
import 'package:nidusjob_mobile/src/utils/router.dart';
import 'package:nidusjob_mobile/src/utils/talker.dart';
import 'package:nidusjob_mobile/src/widgets/floating_chat_button.dart';
import 'package:talker_flutter/talker_flutter.dart';

// Routes where the global chat FAB must NOT appear:
// - auth / onboarding / legal pages (not logged in or irrelevant)
// - messaging pages (have their own chat UI)
// - the 4 main shell tabs (FloatingNavBar provides the chat FAB there)
// - job detail (has its own floating Apply button at the same bottom-right position)
/// Root-level key so snackbars can be shown above any overlay (e.g. modal sheets).
final scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

const _noFabPaths = <String>{
  '/splash', '/onboarding', '/how-it-works',
  '/login', '/signup', '/otp', '/forgot-password', '/reset-password',
  '/terms', '/privacy-policy',
  '/messages', '/messages/thread',
  '/', '/jobs/all', '/companies', '/settings',
  '/jobs/detail',
};

class Applications extends ConsumerStatefulWidget {
  const Applications({super.key});

  @override
  ConsumerState<Applications> createState() => _ApplicationsState();
}

class _ApplicationsState extends ConsumerState<Applications> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Ensure .env is loaded.
      final isConfigured = ref.read(envStatusProvider);
      if (!isConfigured && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              '⚠️ Backend URL not found! Must have forgotten .env file.',
            ),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 5),
          ),
        );
      }

      // FCM disabled — uncomment when Firebase is configured:
      // await FcmService.handleInitialMessage();
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);

    // Keep WsService alive for the lifetime of the app.
    ref.watch(wsServiceProvider);

    // Listen for real-time notification events and show in-app toasts.
    ref.listen<NotificationListState>(notificationListProvider, (prev, next) {
      if (prev == null) return;
      if (next.items.isNotEmpty &&
          prev.items.length < next.items.length &&
          !prev.isLoading) {
        final newest = next.items.first;
        if (!newest.isRead) {
          _showNotificationToast(newest.notificationTypeDisplay,
              newest.data.message);
        }
      }
    });

    final app = MaterialApp.router(
      scaffoldMessengerKey: scaffoldMessengerKey,
      debugShowCheckedModeBanner: false,
      title: 'NidusJob',
      routerConfig: router,
      localizationsDelegates: const [
        quill.FlutterQuillLocalizations.delegate,
      ],
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2CB977)),
        useMaterial3: true,
        textTheme: GoogleFonts.plusJakartaSansTextTheme(),
        snackBarTheme: const SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
        ),
      ),
      // Global chat bubble — shown only on authenticated content pages.
      // Hidden on: auth/splash/legal pages, messaging pages, and the 4 main
      // shell tabs (which have their own chat FAB inside FloatingNavBar).
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Consumer(
          builder: (context, ref, _) {
            final isLoggedIn = ref.watch(isLoggedInForChatProvider);
            final currentPath = ref.watch(currentRoutePathProvider);
            final t =
                (MediaQuery.sizeOf(context).width / 390).clamp(0.75, 1.0);
            final hMargin = 40.0 * t;
            final showFab = isLoggedIn && !_noFabPaths.contains(currentPath);
            return Stack(
              children: [
                child!,
                if (showFab)
                  Positioned(
                    bottom: 24,
                    right: hMargin,
                    child: const FloatingChatButton(),
                  ),
                if (kDebugMode)
                  Positioned(
                    top: MediaQuery.of(context).padding.top + 6,
                    right: 12,
                    child: GestureDetector(
                      onTap: () =>
                          ref.read(routerProvider).push('/debug/logs'),
                      child: Opacity(
                        opacity: 0.75,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.black87,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.bug_report_rounded,
                                  color: Colors.white, size: 16),
                              SizedBox(width: 4),
                              Text(
                                'Logs',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );

    if (kDebugMode) {
      return TalkerWrapper(
        talker: talker,
        options: const TalkerWrapperOptions(enableErrorAlerts: true),
        child: app,
      );
    }
    return app;
  }

  void _showNotificationToast(String title, String body) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 4),
        backgroundColor: AppColors.primaryDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Row(
          children: [
            const Icon(Icons.notifications_active_rounded,
                color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13)),
                  if (body.isNotEmpty)
                    Text(body,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
