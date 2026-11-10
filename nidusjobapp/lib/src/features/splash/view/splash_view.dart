import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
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

  @override
  void initState() {
    super.initState();
    // Quiet entrance (design system motion): fade + small scale, then the
    // wordmark rises 8px. No bounce, no glow.
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _logoScale = Tween<double>(begin: 0.96, end: 1.0).animate(
      CurvedAnimation(
          parent: _ctrl,
          curve: const Interval(0.0, 0.45, curve: Curves.easeOutCubic)),
    );
    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _ctrl,
          curve: const Interval(0.0, 0.4, curve: Curves.easeOutCubic)),
    );
    _textFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _ctrl,
          curve: const Interval(0.4, 0.8, curve: Curves.easeOutCubic)),
    );
    _textSlide =
        Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero).animate(
            CurvedAnimation(
                parent: _ctrl,
                curve:
                    const Interval(0.4, 0.8, curve: Curves.easeOutCubic)));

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
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.brand950,
        body: Stack(
          children: [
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
                        padding: const EdgeInsets.all(AppSpacing.s12),
                        decoration: const BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: AppRadius.lgAll,
                          boxShadow: AppShadows.float,
                        ),
                        child: Image.asset(
                          'assets/images/logomini.png',
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const Center(
                            child: Icon(Icons.work_outline_rounded,
                                color: AppColors.brand950, size: 42),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s24),
                  FadeTransition(
                    opacity: _textFade,
                    child: SlideTransition(
                      position: _textSlide,
                      child: Column(
                        children: [
                          Text(
                            'NidusJob',
                            style: AppText.display
                                .copyWith(color: AppColors.surface),
                          ),
                          const SizedBox(height: AppSpacing.s4),
                          Text(
                            'AI-powered job hunting',
                            style: AppText.label
                                .copyWith(color: AppColors.mint200),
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
              bottom: AppSpacing.s32 + MediaQuery.paddingOf(context).bottom,
              left: 0,
              right: 0,
              child: FadeTransition(
                opacity: _textFade,
                child: Text(
                  'Making careers happen',
                  textAlign: TextAlign.center,
                  style: AppText.caption.copyWith(
                    color: AppColors.surface.withValues(alpha: 0.6),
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
