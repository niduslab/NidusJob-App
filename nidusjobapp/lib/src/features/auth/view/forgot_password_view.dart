import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/auth/view/auth_widgets.dart';
import 'package:nidusjob_mobile/src/features/auth/view/otp_view.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';

class ForgotPasswordView extends ConsumerStatefulWidget {
  const ForgotPasswordView({super.key});

  static const routePath = '/forgot-password';

  @override
  ConsumerState<ForgotPasswordView> createState() =>
      _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends ConsumerState<ForgotPasswordView> {
  final _emailController = TextEditingController();
  final _emailFocusNode = FocusNode();
  bool _loading = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _emailFocusNode.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      context.showErrorSnackBar('Please enter your email address');
      return;
    }

    setState(() => _loading = true);
    final error =
        await ref.read(authProvider.notifier).forgotPassword(email: email);
    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      context.showErrorSnackBar(error);
      return;
    }

    context.push(
      OtpView.routePath,
      extra: OtpArgs(email: email, purpose: 'password_reset'),
    );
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
              AuthBackButton(onPressed: () => context.pop()),
              const SizedBox(height: AppSpacing.s24),
              const AuthLogo(),
              const SizedBox(height: AppSpacing.s32),
              const AuthHeading(
                title: 'Forgot your password?',
                subtitle: 'Enter your email and we will send you a code to '
                    'reset your password.',
              ),
              const SizedBox(height: AppSpacing.s32),
              const AuthLabel('Email address'),
              AuthTextField(
                controller: _emailController,
                focusNode: _emailFocusNode,
                hint: 'alex@example.com',
                icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: AppSpacing.s24),
              AuthPrimaryButton(
                label: 'Send code',
                loading: _loading,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
