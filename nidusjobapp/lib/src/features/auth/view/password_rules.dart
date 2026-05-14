import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';

class PasswordRules extends StatelessWidget {
  final bool hasMinLength;
  final bool hasUppercase;
  final bool hasLowercase;
  final bool hasNumber;
  final bool show;

  const PasswordRules({
    super.key,
    required this.hasMinLength,
    required this.hasUppercase,
    required this.hasLowercase,
    required this.hasNumber,
    required this.show,
  });

  @override
  Widget build(BuildContext context) {
    if (!show) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PasswordRule(label: 'At least 6 characters', met: hasMinLength),
        const SizedBox(height: 4),
        _PasswordRule(label: 'At least one uppercase letter', met: hasUppercase),
        const SizedBox(height: 4),
        _PasswordRule(label: 'At least one lowercase letter', met: hasLowercase),
        const SizedBox(height: 4),
        _PasswordRule(label: 'At least one number', met: hasNumber),
      ],
    );
  }
}

class _PasswordRule extends StatelessWidget {
  final String label;
  final bool met;

  const _PasswordRule({required this.label, required this.met});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          met ? Icons.check_circle : Icons.radio_button_unchecked,
          size: 14,
          color: met ? AppColors.primary : Colors.grey.shade400,
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: met ? AppColors.primary : Colors.grey.shade500,
            fontWeight: met ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ],
    );
  }
}
