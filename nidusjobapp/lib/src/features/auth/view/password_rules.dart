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
    final met = [hasMinLength, hasUppercase, hasLowercase, hasNumber]
        .where((r) => r)
        .length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StrengthBar(met: met),
        const SizedBox(height: AppSpacing.s8),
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

/// 4-part strength bar above the rules: Weak (red) → Fair (amber) →
/// Good (teal) → Strong (green). Colour always comes with the word.
class _StrengthBar extends StatelessWidget {
  final int met;
  const _StrengthBar({required this.met});

  @override
  Widget build(BuildContext context) {
    final (label, color, text) = switch (met) {
      <= 1 => ('Weak', AppColors.error, AppColors.errorText),
      2 => ('Fair', AppColors.warning, AppColors.warningText),
      3 => ('Good', AppColors.brand600, AppColors.brand700),
      _ => ('Strong', AppColors.success, AppColors.successText),
    };
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      label: 'Password strength: $label',
      excludeSemantics: true,
      child: Row(
        children: [
          for (var i = 0; i < 4; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.s4),
            Expanded(
              child: AnimatedContainer(
                duration: reduceMotion ? Duration.zero : AppMotion.base,
                curve: AppMotion.enter,
                height: 4,
                decoration: BoxDecoration(
                  color: i < met ? color : AppColors.border,
                  borderRadius: AppRadius.fullAll,
                ),
              ),
            ),
          ],
          const SizedBox(width: AppSpacing.s12),
          // Min width keeps the bar from jumping as the word changes; grows
          // with large text instead of clipping.
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 52),
            child: Text(
              label,
              textAlign: TextAlign.end,
              style: AppText.caption.copyWith(
                color: text,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
