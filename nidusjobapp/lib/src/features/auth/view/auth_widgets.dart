import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';

/// One look for the sign-in flow (login, sign-up, OTP, forgot / reset
/// password): wordmark, Satoshi heading, themed fields, one primary button.

/// LinkedIn's own colour — a brand mark, used only on its sign-in button.
const _kLinkedIn = Color(0xFF0A66C2);

/// The NidusJob wordmark, used as-is, with a text fallback.
class AuthLogo extends StatelessWidget {
  final double height;
  const AuthLogo({super.key, this.height = 36});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Image.asset(
        // Tightly cropped wordmark. The original Nidusjob.png is a 3750px
        // square with the logo in a thin middle strip, so it rendered tiny.
        'assets/images/nidusjob_wordmark.png',
        height: height,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => Text(
          'NidusJob',
          style: AppText.display.copyWith(color: AppColors.brand950),
        ),
      ),
    );
  }
}

/// 44px back button for full-screen auth steps.
class AuthBackButton extends StatelessWidget {
  final VoidCallback onPressed;
  const AuthBackButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: 'Back',
      style: IconButton.styleFrom(
        backgroundColor: AppColors.sunken,
        foregroundColor: AppColors.title,
        fixedSize: const Size(44, 44),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
      ),
      icon: const Icon(Icons.arrow_back_rounded, size: 20),
    );
  }
}

/// Page title (`display`) + one line of `body` under it.
class AuthHeading extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? badge;

  const AuthHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.display),
        if (badge != null) ...[const SizedBox(height: AppSpacing.s8), badge!],
        if (subtitle != null) ...[
          const SizedBox(height: AppSpacing.s4),
          Text(subtitle!, style: AppText.body),
        ],
      ],
    );
  }
}

/// Field label above an input.
class AuthLabel extends StatelessWidget {
  final String text;
  const AuthLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: AppText.label.copyWith(
          color: AppColors.title,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Themed input decoration for auth fields: `surface` fill, leading icon,
/// border and focus colours from the app theme.
InputDecoration authInputDecoration({
  required String hint,
  IconData? icon,
  Widget? suffix,
  Widget? prefix,
  String? errorText,
}) {
  return InputDecoration(
    hintText: hint,
    errorText: errorText,
    prefixIcon: prefix ?? (icon == null ? null : Icon(icon, size: 20)),
    prefixIconConstraints: prefix == null
        ? null
        : const BoxConstraints(minWidth: 0, minHeight: 0),
    suffixIcon: suffix,
    filled: true,
    fillColor: AppColors.surface,
    contentPadding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.s16,
      vertical: AppSpacing.s12,
    ),
  );
}

/// Single-line auth field (email, name, password…).
class AuthTextField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String hint;
  final IconData? icon;
  final bool obscureText;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final Widget? suffix;

  /// Red line under the field ("Email is required"); null = none.
  final String? errorText;

  const AuthTextField({
    super.key,
    required this.controller,
    this.focusNode,
    required this.hint,
    this.icon,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
    this.onChanged,
    this.suffix,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onSubmitted: onSubmitted,
      onChanged: onChanged,
      style: AppText.body.copyWith(color: AppColors.title),
      decoration: authInputDecoration(
        hint: hint,
        icon: icon,
        suffix: suffix,
        errorText: errorText,
      ),
    );
  }
}

/// Show / hide toggle for password fields (44px target).
class PasswordVisibilityButton extends StatelessWidget {
  final bool visible;
  final VoidCallback onPressed;

  const PasswordVisibilityButton({
    super.key,
    required this.visible,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: visible ? 'Hide password' : 'Show password',
      icon: Icon(
        visible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
        size: 20,
        color: AppColors.muted,
      ),
    );
  }
}

/// Full-width primary action. [onPressed] null = disabled; while [loading]
/// it keeps its colour and shows a spinner.
class AuthPrimaryButton extends StatelessWidget {
  final String label;
  final bool loading;
  final VoidCallback? onPressed;

  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.loading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: FilledButton(
        onPressed: onPressed == null ? null : (loading ? () {} : onPressed),
        child: loading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.surface,
                ),
              )
            : Text(label),
      ),
    );
  }
}

/// "New to NidusJob? Create account" — one line of text with a link.
class AuthFooterLink extends StatelessWidget {
  final String question;
  final String action;
  final VoidCallback onTap;

  const AuthFooterLink({
    super.key,
    required this.question,
    required this.action,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(child: Text(question, style: AppText.label)),
        TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
            minimumSize: const Size(0, 40),
          ),
          child: Text(action),
        ),
      ],
    );
  }
}

/// "Or continue with" rule between the form and the social buttons.
class AuthOrDivider extends StatelessWidget {
  final String label;
  const AuthOrDivider({super.key, this.label = 'Or continue with'});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
          child: Text(label, style: AppText.caption),
        ),
        const Expanded(child: Divider()),
      ],
    );
  }
}

/// Google + LinkedIn sign-in, as outlined buttons with the brands' marks.
class AuthSocialButtons extends StatelessWidget {
  final bool googleLoading;
  final bool linkedInLoading;
  final VoidCallback onGoogle;
  final VoidCallback onLinkedIn;

  const AuthSocialButtons({
    super.key,
    required this.googleLoading,
    required this.linkedInLoading,
    required this.onGoogle,
    required this.onLinkedIn,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SocialButton(
            label: 'Google',
            icon: const FaIcon(
              FontAwesomeIcons.google,
              size: 18,
              color: AppColors.title,
            ),
            loading: googleLoading,
            onPressed: googleLoading ? null : onGoogle,
          ),
        ),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          child: _SocialButton(
            label: 'LinkedIn',
            icon: const FaIcon(
              FontAwesomeIcons.linkedin,
              size: 18,
              color: _kLinkedIn,
            ),
            loading: linkedInLoading,
            onPressed: linkedInLoading ? null : onLinkedIn,
          ),
        ),
      ],
    );
  }
}

class _SocialButton extends StatelessWidget {
  final String label;
  final Widget icon;
  final VoidCallback? onPressed;
  final bool loading;

  const _SocialButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    required this.loading,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (loading)
            const SizedBox(
              height: 18,
              width: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.brand950,
              ),
            )
          else
            icon,
          const SizedBox(width: AppSpacing.s8),
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}
