import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';

extension AppSnackBars on BuildContext {
  void showErrorSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(this).showErrorSnackBar(message);
  }

  void showSuccessSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(this).showSuccessSnackBar(message);
  }
}

extension AppSnackBarsOnMessenger on ScaffoldMessengerState {
  void showErrorSnackBar(String message) {
    showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: Colors.red.shade700,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  void showSuccessSnackBar(String message) {
    showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: AppColors.primary,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }
}
