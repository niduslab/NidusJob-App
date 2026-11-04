import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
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
  bool get _canSubmit => _passwordValid && !_loading;

  @override
  void initState() {
    super.initState();
    _newPasswordController.addListener(() => setState(() {}));
    for (final fn in [_newPasswordFocusNode, _confirmFocusNode]) {
      fn.addListener(() => setState(() {}));
    }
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
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 40,
            bottom: 40 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () => context.go(LoginView.routePath),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.grey100,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.arrow_back,
                    color: AppColors.black87,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(height: 40),

              Center(
                child: SizedBox(
                  height: 80,
                  width: 250,
                  child: Image.asset(
                    'assets/images/Nidusjob.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Center(
                      child: Text(
                        'NidusJob',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 60),

              const Text(
                'Set New Password',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: AppColors.black87,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Your new password must be different from previously used passwords.',
                style: TextStyle(
                  fontSize: 15,
                  color: AppColors.grey600,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 48),

              const Text(
                'New Password',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.black87,
                ),
              ),
              const SizedBox(height: 8),
              _buildPasswordField(
                controller: _newPasswordController,
                focusNode: _newPasswordFocusNode,
                hint: '••••••••',
                visible: _newVisible,
                onToggle: () => setState(() => _newVisible = !_newVisible),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 10),
              PasswordRules(
                hasMinLength: _hasMinLength,
                hasUppercase: _hasUppercase,
                hasLowercase: _hasLowercase,
                hasNumber: _hasNumber,
                show: _newPasswordController.text.isNotEmpty,
              ),
              const SizedBox(height: 24),

              const Text(
                'Confirm Password',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.black87,
                ),
              ),
              const SizedBox(height: 8),
              _buildPasswordField(
                controller: _confirmController,
                focusNode: _confirmFocusNode,
                hint: '••••••••',
                visible: _confirmVisible,
                onToggle: () =>
                    setState(() => _confirmVisible = !_confirmVisible),
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 40),

              GestureDetector(
                onTap: _canSubmit ? _submit : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: double.infinity,
                  height: 56,
                  decoration: BoxDecoration(
                    color: _canSubmit
                        ? AppColors.primaryDark
                        : AppColors.grey300,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: _loading
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Reset Password',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String hint,
    required bool visible,
    required VoidCallback onToggle,
    TextInputAction textInputAction = TextInputAction.next,
    ValueChanged<String>? onSubmitted,
  }) {
    final focused = focusNode.hasFocus;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.grey50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: focused ? AppColors.primary : AppColors.grey200,
          width: focused ? 2.0 : 1.5,
        ),
        boxShadow: focused
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.2),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: Row(
        children: [
          Icon(
            Icons.lock_outline,
            color: focused ? AppColors.primary : AppColors.grey500,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              obscureText: !visible,
              textInputAction: textInputAction,
              onSubmitted: onSubmitted,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(color: AppColors.grey400),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
              ),
              style: const TextStyle(fontSize: 16, color: AppColors.black87),
            ),
          ),
          GestureDetector(
            onTap: onToggle,
            child: Icon(
              visible ? Icons.visibility_off : Icons.visibility,
              color: focused ? AppColors.primary : AppColors.grey500,
              size: 22,
            ),
          ),
        ],
      ),
    );
  }
}
