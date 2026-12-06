import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_gear_scope.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_launcher.dart';
import 'package:nidusjob_mobile/src/features/notifications/provider/notification_list_provider.dart';
import 'package:nidusjob_mobile/src/provider/env_provider.dart';
// ignore: unused_import
import 'package:nidusjob_mobile/src/services/fcm/fcm_service.dart';
import 'package:nidusjob_mobile/src/services/websocket/ws_service.dart';
import 'package:nidusjob_mobile/src/utils/router.dart';
import 'package:nidusjob_mobile/src/utils/talker.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/widgets/floating_chat_button.dart';
import 'package:talker_flutter/talker_flutter.dart';
import 'package:nidusjob_mobile/src/const/app_theme.dart';

// Routes where the global chat FAB must NOT appear:
// - auth / onboarding / legal pages (not logged in or irrelevant)
// - messaging pages (have their own chat UI)
// - the 4 main shell tabs (FloatingNavBar provides the chat FAB there)
// - job detail (has its own floating Apply button at the same bottom-right position)
/// Root-level key so snackbars can be shown above any overlay (e.g. modal sheets).
final scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

const _noFabPaths = <String>{
  '/splash', '/onboarding', '/how-it-works', '/maintenance',
  '/login', '/signup', '/otp', '/forgot-password', '/reset-password',
  '/terms', '/privacy-policy', '/return-refund-policy',
  '/jobs/external', // has its own FAB
  '/settings/checkout', // pay bar sits at the bottom
  '/messages', '/messages/thread',
  '/', '/jobs/all', '/companies', '/settings',
  '/jobs/detail',
  '/support', // has its own "New Ticket" FAB
  '/verification', // submit button sits at the bottom
};

/// The 4 main shell tabs (their messages button sits beside the nav bar).
const _shellTabPaths = <String>{'/', '/jobs/all', '/companies', '/settings'};

class Applications extends ConsumerStatefulWidget {
  const Applications({super.key});

  @override
  ConsumerState<Applications> createState() => _ApplicationsState();
}

class _ApplicationsState extends ConsumerState<Applications> {
  // Nijo slides away while the user scrolls down so it doesn't cover
  // content, and comes back on scroll up, shortly after scrolling stops,
  // or on a new page.
  final _nijoVisible = ValueNotifier<bool>(true);
  Timer? _nijoShowTimer;

  void _showNijo() {
    _nijoShowTimer?.cancel();
    _nijoVisible.value = true;
  }

  bool _onPageScroll(ScrollNotification n) {
    // Horizontal card rows (companies, jobs) don't hide Nijo.
    if (n.metrics.axis != Axis.vertical) return false;
    if (n is UserScrollNotification) {
      if (n.direction == ScrollDirection.reverse) {
        _nijoShowTimer?.cancel();
        _nijoVisible.value = false;
      } else if (n.direction == ScrollDirection.forward) {
        _showNijo();
      }
    } else if (n is ScrollEndNotification && !_nijoVisible.value) {
      _nijoShowTimer?.cancel();
      _nijoShowTimer = Timer(const Duration(milliseconds: 900), _showNijo);
    }
    return false;
  }

  @override
  void dispose() {
    _nijoShowTimer?.cancel();
    _nijoVisible.dispose();
    super.dispose();
  }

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
            backgroundColor: AppColors.error,
            duration: Duration(seconds: 5),
          ),
        );
      }

      await FcmService.handleInitialMessage();
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);

    // Keep WsService alive for the lifetime of the app.
    ref.watch(wsServiceProvider);

    // A new page always starts with Nijo visible.
    ref.listen<String>(currentRoutePathProvider, (_, _) => _showNijo());

    // Listen for real-time notification events and show in-app toasts.
    ref.listen<NotificationListState>(notificationListProvider, (prev, next) {
      if (prev == null) return;
      if (next.items.isNotEmpty &&
          prev.items.length < next.items.length &&
          !prev.isLoading) {
        final newest = next.items.first;
        if (!newest.isRead) {
          _showNotificationToast(
            newest.notificationTypeDisplay,
            newest.data.message,
          );
        }
      }
    });

    final app = MaterialApp.router(
      scaffoldMessengerKey: scaffoldMessengerKey,
      debugShowCheckedModeBanner: false,
      title: 'NidusJob',
      routerConfig: router,
      localizationsDelegates: const [quill.FlutterQuillLocalizations.delegate],
      // Design-system theme: tokens, bundled Satoshi + Inter (no runtime
      // font download). See lib/src/const/app_theme.dart.
      theme: buildAppTheme(),
      // Global chat bubble — shown only on authenticated content pages.
      // Hidden on: auth/splash/legal pages, messaging pages, and the 4 main
      // shell tabs (which have their own chat FAB inside FloatingNavBar).
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Consumer(
          builder: (context, ref, _) {
            final isLoggedIn = ref.watch(isLoggedInForChatProvider);
            final currentPath = ref.watch(currentRoutePathProvider);
            // A sheet, dialog or edit form is on top: keep both buttons off
            // it (they're drawn above every route, sheets included).
            final pagelessOnTop = ref.watch(pagelessRouteOnTopProvider);
            final t = (MediaQuery.sizeOf(context).width / 390).clamp(0.75, 1.0);
            final hMargin = 40.0 * t;
            // Ticket detail (/support/:id) and invitation detail
            // (/interviews/:token) have an action bar at the bottom.
            // Nijo's pages have their own input bar at the bottom.
            final showFab =
                isLoggedIn &&
                !pagelessOnTop &&
                !_noFabPaths.contains(currentPath) &&
                !currentPath.startsWith('/support/') &&
                !currentPath.startsWith('/interviews/') &&
                !currentPath.startsWith('/offer/') &&
                !currentPath.startsWith('/jobs/open/') &&
                !currentPath.startsWith('/assistant');
            // Nijo floats above the messages button: on the shell tabs (whose
            // messages button sits beside the nav bar) and on every page that
            // shows the global one. Never inside Nijo itself.
            final onTab = _shellTabPaths.contains(currentPath);
            final showNijo =
                isLoggedIn && !pagelessOnTop && (onTab || showFab);
            // Tabs: SafeArea + nav bar (6 below, 64 tall). Pages: the
            // messages button (24 below, 56 tall). Then a 12px gap.
            final nijoBottom = onTab
                ? MediaQuery.viewPaddingOf(context).bottom + 6 + 64 + 12
                : 24.0 + 56 + 12;
            // Same right edge as the messages button under it (the nav bar
            // uses 12 / 16 side margins, pages use hMargin).
            final nijoRight = onTab
                ? (MediaQuery.sizeOf(context).width < 400
                      ? AppSpacing.s12
                      : AppSpacing.s16)
                : hMargin;
            return Stack(
              children: [
                // Every Nijo wears what the user earned (+ festival outfit).
                NotificationListener<ScrollNotification>(
                  onNotification: _onPageScroll,
                  child: NijoGearHost(signedIn: isLoggedIn, child: child!),
                ),
                if (showFab)
                  Positioned(
                    bottom: 24,
                    right: hMargin,
                    child: const FloatingChatButton(),
                  ),
                if (showNijo)
                  Positioned(
                    bottom: nijoBottom,
                    right: nijoRight,
                    child: ValueListenableBuilder<bool>(
                      valueListenable: _nijoVisible,
                      builder: (context, visible, launcher) => IgnorePointer(
                        ignoring: !visible,
                        child: AnimatedSlide(
                          offset: visible ? Offset.zero : const Offset(1.6, 0),
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          child: AnimatedOpacity(
                            opacity: visible ? 1 : 0,
                            duration: const Duration(milliseconds: 180),
                            child: launcher,
                          ),
                        ),
                      ),
                      child: const NijoLauncher(),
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
    ScaffoldMessenger.of(context).showNotificationSnackBar(title, body);
  }
}
