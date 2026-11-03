import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';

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
      child: Scaffold(
        backgroundColor: AppColors.primaryDarkest,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.build_circle_outlined,
                      color: Colors.white, size: 64),
                  const SizedBox(height: 24),
                  const Text(
                    "We're down for maintenance",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    message.isNotEmpty ? message : "We're back shortly.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
