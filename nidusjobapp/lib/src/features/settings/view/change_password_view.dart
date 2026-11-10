import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/auth/view/password_rules.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';

class ChangePasswordView extends ConsumerStatefulWidget {
  static const routePath = '/settings/change-password';

  const ChangePasswordView({super.key});

  @override
  ConsumerState<ChangePasswordView> createState() => _ChangePasswordViewState();
}

class _ChangePasswordViewState extends ConsumerState<ChangePasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _oldCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _oldVisible = false;
  bool _newVisible = false;
  bool _confirmVisible = false;
  bool _loading = false;
  bool _newFocused = false;

  @override
  void dispose() {
    _oldCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  bool get _hasMinLength => _newCtrl.text.length >= 6;
  bool get _hasUppercase => _newCtrl.text.contains(RegExp(r'[A-Z]'));
  bool get _hasLowercase => _newCtrl.text.contains(RegExp(r'[a-z]'));
  bool get _hasNumber => _newCtrl.text.contains(RegExp(r'[0-9]'));

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final err = await ref.read(authProvider.notifier).changePassword(
          oldPassword: _oldCtrl.text.trim(),
          newPassword: _newCtrl.text.trim(),
          newPasswordConfirm: _confirmCtrl.text.trim(),
        );
    if (!mounted) return;
    setState(() => _loading = false);
    if (err != null) {
      context.showErrorSnackBar(err);
    } else {
      context.showSuccessSnackBar('Password changed successfully.');
      _oldCtrl.clear();
      _newCtrl.clear();
      _confirmCtrl.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: const AppHeader(title: 'Change password', showBell: false),
      body: SingleChildScrollView(
        padding: EdgeInsets.only(
          left: AppSpacing.s16,
          right: AppSpacing.s16,
          top: AppSpacing.s16,
          bottom: AppSpacing.s24 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Info note ──────────────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(AppSpacing.s12),
                decoration: const BoxDecoration(
                  color: AppColors.sunken,
                  borderRadius: AppRadius.mdAll,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded,
                        size: 18, color: AppColors.brand600),
                    const SizedBox(width: AppSpacing.s8),
                    Expanded(
                      child: Text(
                        'Use a strong password that you don\'t use elsewhere.',
                        style: AppText.label.copyWith(
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s16),

              // ── Fields card ────────────────────────────────────────────
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _FieldLabel('Current password'),
                    const SizedBox(height: AppSpacing.s8),
                    _PasswordField(
                      controller: _oldCtrl,
                      hintText: 'Enter current password',
                      visible: _oldVisible,
                      onToggleVisible: () =>
                          setState(() => _oldVisible = !_oldVisible),
                      validator: (v) =>
                          (v == null || v.isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    const _FieldLabel('New password'),
                    const SizedBox(height: AppSpacing.s8),
                    Focus(
                      onFocusChange: (f) => setState(() => _newFocused = f),
                      child: _PasswordField(
                        controller: _newCtrl,
                        hintText: 'Enter new password',
                        visible: _newVisible,
                        onToggleVisible: () =>
                            setState(() => _newVisible = !_newVisible),
                        onChanged: (_) => setState(() {}),
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Required';
                          if (v.length < 6) return 'At least 6 characters';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s8),
                    PasswordRules(
                      show: _newFocused || _newCtrl.text.isNotEmpty,
                      hasMinLength: _hasMinLength,
                      hasUppercase: _hasUppercase,
                      hasLowercase: _hasLowercase,
                      hasNumber: _hasNumber,
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    const _FieldLabel('Confirm new password'),
                    const SizedBox(height: AppSpacing.s8),
                    _PasswordField(
                      controller: _confirmCtrl,
                      hintText: 'Re-enter new password',
                      visible: _confirmVisible,
                      onToggleVisible: () =>
                          setState(() => _confirmVisible = !_confirmVisible),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Required';
                        if (v != _newCtrl.text) return 'Passwords do not match';
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s24),

              // ── Submit ─────────────────────────────────────────────────
              FilledButton(
                onPressed: _loading ? null : _submit,
                child: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        // Disabled while loading (light fill) → dark spinner.
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: AppColors.muted),
                      )
                    : const Text('Update password'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppText.label.copyWith(
        color: AppColors.title,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _PasswordField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final bool visible;
  final VoidCallback onToggleVisible;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;

  const _PasswordField({
    required this.controller,
    required this.hintText,
    required this.visible,
    required this.onToggleVisible,
    this.validator,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: !visible,
      onChanged: onChanged,
      validator: validator,
      style: AppText.body.copyWith(color: AppColors.title),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: AppText.body.copyWith(color: AppColors.subtle),
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s16, vertical: 14),
        enabledBorder: const OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(color: AppColors.borderStrong),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(color: AppColors.brand600, width: 1.5),
        ),
        errorBorder: const OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: const OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(color: AppColors.error, width: 1.5),
        ),
        suffixIcon: IconButton(
          tooltip: visible ? 'Hide password' : 'Show password',
          icon: Icon(
            visible ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            size: 20,
            color: AppColors.muted,
          ),
          onPressed: onToggleVisible,
        ),
      ),
    );
  }
}
