import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';

/// Full-screen kill-switch shown when the backend has maintenance mode on.
/// Non-dismissible — no back navigation, no way to reach login/home.
class MaintenanceView extends StatelessWidget {
  static const routePath = '/maintenance';

  final String message;

  const MaintenanceView({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: AppColors.brand950,
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        color: AppColors.surface.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.build_circle_outlined,
                          color: AppColors.mint200, size: 44),
                    ),
                    const SizedBox(height: AppSpacing.s24),
                    Text(
                      "We're down for maintenance",
                      textAlign: TextAlign.center,
                      style: AppText.headline.copyWith(color: AppColors.surface),
                    ),
                    const SizedBox(height: AppSpacing.s12),
                    Text(
                      message.isNotEmpty ? message : "We're back shortly.",
                      textAlign: TextAlign.center,
                      style: AppText.body.copyWith(
                        color: AppColors.surface.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
