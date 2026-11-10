import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/auth/view/auth_widgets.dart';
import 'package:nidusjob_mobile/src/features/auth/view/login_view.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/features/auth/view/password_rules.dart';

class ResetPasswordArgs {
  final String email;
  final String resetToken;
  const ResetPasswordArgs({required this.email, required this.resetToken});
}

class ResetPasswordView extends ConsumerStatefulWidget {
  const ResetPasswordView({super.key, required this.args});

  static const routePath = '/reset-password';

  final ResetPasswordArgs args;

  @override
  ConsumerState<ResetPasswordView> createState() => _ResetPasswordViewState();
}

class _ResetPasswordViewState extends ConsumerState<ResetPasswordView> {
  final _newPasswordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _newPasswordFocusNode = FocusNode();
  final _confirmFocusNode = FocusNode();
  bool _newVisible = false;
  bool _confirmVisible = false;
  bool _loading = false;

  bool get _hasMinLength => _newPasswordController.text.length >= 6;
  bool get _hasUppercase =>
      _newPasswordController.text.contains(RegExp(r'[A-Z]'));
  bool get _hasLowercase =>
      _newPasswordController.text.contains(RegExp(r'[a-z]'));
  bool get _hasNumber =>
      _newPasswordController.text.contains(RegExp(r'[0-9]'));
  bool get _passwordValid =>
      _hasMinLength && _hasUppercase && _hasLowercase && _hasNumber;

  @override
  void initState() {
    super.initState();
    _newPasswordController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _newPasswordController.dispose();
    _confirmController.dispose();
    _newPasswordFocusNode.dispose();
    _confirmFocusNode.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_passwordValid) {
      context.showErrorSnackBar('Password does not meet the requirements');
      return;
    }
    final newPass = _newPasswordController.text;
    final confirm = _confirmController.text;
    if (confirm.isEmpty) {
      context.showErrorSnackBar('Please confirm your password');
      return;
    }
    if (newPass != confirm) {
      context.showErrorSnackBar('Passwords do not match');
      return;
    }

    setState(() => _loading = true);
    final error = await ref.read(authProvider.notifier).resetPassword(
      email: widget.args.email,
      resetToken: widget.args.resetToken,
      newPassword: newPass,
      newPasswordConfirm: confirm,
    );
    if (!mounted) return;

    if (error != null) {
      setState(() => _loading = false);
      context.showErrorSnackBar(error);
      return;
    }

    final loginResult = await ref.read(authProvider.notifier).login(
      email: widget.args.email,
      password: newPass,
    );
    if (!mounted) return;

    if (loginResult.error != null) {
      setState(() => _loading = false);
      context.go(LoginView.routePath);
    }
    // On success: router auto-redirects to FeedView via authProvider state change.
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.s24,
            AppSpacing.s16,
            AppSpacing.s24,
            AppSpacing.s32 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AuthBackButton(onPressed: () => context.go(LoginView.routePath)),
              const SizedBox(height: AppSpacing.s24),
              const AuthLogo(),
              const SizedBox(height: AppSpacing.s32),
              const AuthHeading(
                title: 'Set a new password',
                subtitle: 'Your new password must be different from '
                    'passwords you used before.',
              ),
              const SizedBox(height: AppSpacing.s32),
              const AuthLabel('New password'),
              AuthTextField(
                controller: _newPasswordController,
                focusNode: _newPasswordFocusNode,
                hint: '••••••••',
                icon: Icons.lock_outline_rounded,
                obscureText: !_newVisible,
                suffix: PasswordVisibilityButton(
                  visible: _newVisible,
                  onPressed: () => setState(() => _newVisible = !_newVisible),
                ),
              ),
              const SizedBox(height: AppSpacing.s8),
              PasswordRules(
                hasMinLength: _hasMinLength,
                hasUppercase: _hasUppercase,
                hasLowercase: _hasLowercase,
                hasNumber: _hasNumber,
                show: _newPasswordController.text.isNotEmpty,
              ),
              const SizedBox(height: AppSpacing.s16),
              const AuthLabel('Confirm password'),
              AuthTextField(
                controller: _confirmController,
                focusNode: _confirmFocusNode,
                hint: '••••••••',
                icon: Icons.lock_outline_rounded,
                obscureText: !_confirmVisible,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                suffix: PasswordVisibilityButton(
                  visible: _confirmVisible,
                  onPressed: () =>
                      setState(() => _confirmVisible = !_confirmVisible),
                ),
              ),
              const SizedBox(height: AppSpacing.s32),
              AuthPrimaryButton(
                label: 'Reset password',
                loading: _loading,
                onPressed: _passwordValid ? _submit : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
