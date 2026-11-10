import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';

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
        const SizedBox(height: AppSpacing.s4),
        _PasswordRule(label: 'At least one uppercase letter', met: hasUppercase),
        const SizedBox(height: AppSpacing.s4),
        _PasswordRule(label: 'At least one lowercase letter', met: hasLowercase),
        const SizedBox(height: AppSpacing.s4),
        _PasswordRule(label: 'At least one number', met: hasNumber),
      ],
    );
  }
}

/// One rule: green check + `successText` when met, grey ring + `muted`
/// while not.
class _PasswordRule extends StatelessWidget {
  final String label;
  final bool met;

  const _PasswordRule({required this.label, required this.met});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          met ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          size: 16,
          color: met ? AppColors.success : AppColors.subtle,
        ),
        const SizedBox(width: AppSpacing.s8),
        Expanded(
          child: Text(
            label,
            style: AppText.caption.copyWith(
              color: met ? AppColors.successText : AppColors.muted,
              fontWeight: met ? FontWeight.w500 : FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }
}
