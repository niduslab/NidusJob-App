import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/app_version/provider/app_version_provider.dart';
import 'package:nidusjob_mobile/src/features/app_version/view/maintenance_view.dart';
import 'package:nidusjob_mobile/src/features/app_version/view/update_dialog.dart';
import 'package:nidusjob_mobile/src/features/auth/view/login_view.dart';
import 'package:nidusjob_mobile/src/features/onboarding/view/onboarding_view.dart';
import 'package:nidusjob_mobile/src/utils/router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SplashView extends ConsumerStatefulWidget {
  static const routePath = '/splash';

  const SplashView({super.key});

  @override
  ConsumerState<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends ConsumerState<SplashView>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _logoScale;
  late Animation<double> _logoFade;
  late Animation<double> _textFade;
  late Animation<Offset> _textSlide;
  late Animation<double> _ringExpand;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    _logoScale = Tween<double>(begin: 0.55, end: 1.0).animate(
      CurvedAnimation(
          parent: _ctrl,
          curve: const Interval(0.0, 0.5, curve: Curves.elasticOut)),
    );
    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _ctrl,
          curve: const Interval(0.0, 0.35, curve: Curves.easeOut)),
    );
    _textFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _ctrl,
          curve: const Interval(0.45, 0.75, curve: Curves.easeOut)),
    );
    _textSlide =
        Tween<Offset>(begin: const Offset(0, 0.4), end: Offset.zero).animate(
            CurvedAnimation(
                parent: _ctrl,
                curve:
                    const Interval(0.45, 0.75, curve: Curves.easeOutCubic)));
    _ringExpand = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _ctrl,
          curve: const Interval(0.0, 0.6, curve: Curves.easeOut)),
    );

    _ctrl.forward();
    Timer(const Duration(milliseconds: 2600), _navigate);
  }

  Future<void> _navigate() async {
    if (!mounted) return;

    final versionResult = await ref.read(appVersionRepositoryProvider).check(
          platform: defaultTargetPlatform == TargetPlatform.iOS
              ? 'ios'
              : 'android',
          version: (await PackageInfo.fromPlatform()).version,
        );
    if (!mounted) return;
    // Fail-open: any error (offline, timeout, bad response) is treated as
    // "nothing to report" — a version gate must never brick the app.
    final gate = versionResult.fold((_) => null, (data) => data);

    if (gate != null && gate.isMaintenance) {
      context.go(MaintenanceView.routePath, extra: gate.maintenanceMessage);
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final seen = prefs.getBool('nidus_onboarding_seen') ?? false;
    if (seen) {
      context.go(LoginView.routePath);
    } else {
      context.go(OnboardingView.routePath);
    }

    if (gate == null) return;
    final dialogContext = ref.read(navigatorKeyProvider).currentContext;
    if (dialogContext == null || !dialogContext.mounted) return;
    if (gate.updateRequired) {
      showUpdateDialog(
        dialogContext,
        dismissible: false,
        message: gate.updateMessage.isNotEmpty
            ? gate.updateMessage
            : 'This version is no longer supported. Please update to continue.',
        storeUrl: gate.storeUrl,
      );
    } else if (gate.updateAvailable) {
      showUpdateDialog(
        dialogContext,
        dismissible: true,
        message: gate.updateMessage.isNotEmpty
            ? gate.updateMessage
            : 'Version ${gate.latestVersion} is available.',
        storeUrl: gate.storeUrl,
      );
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryDarkest,
      body: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, _) => Stack(
          children: [
            // Background radial glow
            Center(
              child: Opacity(
                opacity: _ringExpand.value * 0.25,
                child: Container(
                  width: 320 * _ringExpand.value,
                  height: 320 * _ringExpand.value,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.primary.withValues(alpha: 0.6),
                        AppColors.primary.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Expanding rings
            Center(
              child: CustomPaint(
                size: const Size(300, 300),
                painter: _SplashRingPainter(_ringExpand.value),
              ),
            ),
            // Logo + wordmark
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FadeTransition(
                    opacity: _logoFade,
                    child: ScaleTransition(
                      scale: _logoScale,
                      child: Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          // Gradient: top-right highlight → bottom-left shadow
                          // simulates a light source from the top-right
                          gradient: const LinearGradient(
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                            colors: [
                              Color(0xFF48E898), // bright highlight
                              Color(0xFF2CB977), // AppColors.primary mid
                              Color(0xFF1A8A58), // shadow side
                            ],
                            stops: [0.0, 0.45, 1.0],
                          ),
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            // Main directional shadow — light from top-right,
                            // shadow falls to bottom-left
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.55),
                              blurRadius: 22,
                              spreadRadius: 1,
                              offset: const Offset(-5, 10),
                            ),
                            // Soft ambient fill shadow
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.18),
                              blurRadius: 44,
                              spreadRadius: 6,
                              offset: const Offset(0, 4),
                            ),
                            // Specular highlight on the top-right edge
                            BoxShadow(
                              color: Colors.white.withValues(alpha: 0.22),
                              blurRadius: 6,
                              spreadRadius: 0,
                              offset: const Offset(4, -4),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: Image.asset(
                            'assets/images/logomini.png',
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Center(
                              child: Icon(Icons.work_outline,
                                  color: Colors.black, size: 42),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  FadeTransition(
                    opacity: _textFade,
                    child: SlideTransition(
                      position: _textSlide,
                      child: Column(
                        children: [
                          const Text(
                            'NidusJob',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 34,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -1,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'AI-Powered Job Hunting',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.55),
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Bottom tagline
            Positioned(
              bottom: 48,
              left: 0,
              right: 0,
              child: FadeTransition(
                opacity: _textFade,
                child: Text(
                  'Making careers happen',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.28),
                    fontSize: 13,
                    letterSpacing: 1.2,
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

class _SplashRingPainter extends CustomPainter {
  final double progress;
  _SplashRingPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    for (int i = 0; i < 3; i++) {
      final t = (progress - i * 0.15).clamp(0.0, 1.0);
      if (t <= 0) continue;
      canvas.drawCircle(
        center,
        40 + t * (80 + i * 28),
        Paint()
          ..color = AppColors.primary.withValues(alpha: (1.0 - t) * 0.18)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
  }

  @override
  bool shouldRepaint(_SplashRingPainter old) => old.progress != progress;
}
