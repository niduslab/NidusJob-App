import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/auth/view/auth_widgets.dart';
import 'package:nidusjob_mobile/src/features/auth/view/forgot_password_view.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/features/auth/view/otp_view.dart';
import 'package:nidusjob_mobile/src/features/auth/view/signup_view.dart';
import 'package:url_launcher/url_launcher.dart';

class LoginView extends ConsumerStatefulWidget {
  const LoginView({super.key});

  static const routePath = '/login';

  @override
  ConsumerState<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends ConsumerState<LoginView> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocusNode = FocusNode();
  final _passwordFocusNode = FocusNode();
  bool _isPasswordVisible = false;
  bool _loading = false;
  bool _googleLoading = false;
  bool _linkedInLoading = false;

  void _onFocusChange(FocusNode node, TextEditingController controller) {
    if (node.hasFocus && controller.text.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !node.hasFocus) return;
        controller.selection = TextSelection(
          baseOffset: 0,
          extentOffset: controller.text.length,
        );
      });
    }
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _emailFocusNode.addListener(
      () => _onFocusChange(_emailFocusNode, _emailController),
    );
    _passwordFocusNode.addListener(
      () => _onFocusChange(_passwordFocusNode, _passwordController),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      context.showErrorSnackBar('Please fill in all fields');
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    setState(() => _loading = true);
    final result = await ref
        .read(authProvider.notifier)
        .login(email: email, password: password);
    if (!mounted) return;
    setState(() => _loading = false);

    if (result.error == null) return; // router redirect handles success

    // The owner deactivated this account: offer to turn it back on.
    if (result.code == 'ACCOUNT_DEACTIVATED' && result.reactivationToken != null) {
      await _offerReactivation(result.reactivationToken!, email, password);
      return;
    }

    if (result.code == 'EMAIL_NOT_VERIFIED') {
      messenger.showErrorSnackBar('Please verify your email first.');
      context.push(
        OtpView.routePath,
        extra: OtpArgs(email: email, purpose: 'registration'),
      );
      return;
    }

    messenger.showErrorSnackBar(result.error!);
  }

  /// "Welcome back!" — reactivate, then sign in with the same details
  /// (web: Signin `ReactivateDialog`).
  Future<void> _offerReactivation(
      String token, String email, String password) async {
    final messenger = ScaffoldMessenger.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Center(
            child: AppIconTile(Icons.wb_twilight_rounded, size: 48)),
        title: const Text('Welcome back!'),
        content: const Text(
          'Your account is deactivated. Reactivate it to sign in: employers '
          'will see your profile again, and Nijo and your job alerts start '
          'again.',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            style: TextButton.styleFrom(foregroundColor: AppColors.title),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reactivate my account'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    setState(() => _loading = true);
    final error = await ref.read(authProvider.notifier).reactivateAndLogin(
        token: token, email: email, password: password);
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null) {
      messenger.showErrorSnackBar("Couldn't reactivate: $error");
    } else {
      messenger.showSuccessSnackBar('Welcome back! Your account is active again.');
    }
  }

  Future<void> _loginWithGoogle() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _googleLoading = true);
    final error = await ref.read(authProvider.notifier).loginWithGoogle();
    if (!mounted) return;
    setState(() => _googleLoading = false);
    if (error != null) messenger.showErrorSnackBar(error);
  }

  Future<void> _loginWithLinkedIn() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _linkedInLoading = true);
    final error = await ref.read(authProvider.notifier).loginWithLinkedIn();
    if (!mounted) return;
    setState(() => _linkedInLoading = false);
    if (error != null) messenger.showErrorSnackBar(error);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.translucent,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.s24,
              AppSpacing.s32,
              AppSpacing.s24,
              AppSpacing.s32 + MediaQuery.of(context).viewInsets.bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AuthLogo(),
                const SizedBox(height: AppSpacing.s32 + AppSpacing.s16),
                const AuthHeading(
                  title: 'Welcome back',
                  subtitle: 'Sign in to let AI find your dream job.',
                ),
                const SizedBox(height: AppSpacing.s32),

                // Email
                const AuthLabel('Email address'),
                AuthTextField(
                  controller: _emailController,
                  focusNode: _emailFocusNode,
                  hint: 'alex@example.com',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpacing.s16),

                // Password
                const AuthLabel('Password'),
                AuthTextField(
                  controller: _passwordController,
                  focusNode: _passwordFocusNode,
                  hint: '••••••••',
                  icon: Icons.lock_outline_rounded,
                  obscureText: !_isPasswordVisible,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _login(),
                  suffix: PasswordVisibilityButton(
                    visible: _isPasswordVisible,
                    onPressed: () => setState(
                        () => _isPasswordVisible = !_isPasswordVisible),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => context.push(ForgotPasswordView.routePath),
                    child: const Text('Forgot password?'),
                  ),
                ),
                const SizedBox(height: AppSpacing.s16),

                AuthPrimaryButton(
                  label: 'Sign in',
                  loading: _loading,
                  onPressed: _login,
                ),
                const SizedBox(height: AppSpacing.s12),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton(
                    onPressed: () => context.push(SignupView.routePath),
                    child: const Text('Create an account'),
                  ),
                ),
                const SizedBox(height: AppSpacing.s24),

                const AuthOrDivider(),
                const SizedBox(height: AppSpacing.s24),
                AuthSocialButtons(
                  googleLoading: _googleLoading,
                  linkedInLoading: _linkedInLoading,
                  onGoogle: _loginWithGoogle,
                  onLinkedIn: _loginWithLinkedIn,
                ),
                const SizedBox(height: AppSpacing.s32),

                // Employers sign up on the web.
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(AppSpacing.s16,
                      AppSpacing.s12, AppSpacing.s8, AppSpacing.s12),
                  decoration: const BoxDecoration(
                    color: AppColors.sunken,
                    borderRadius: AppRadius.mdAll,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Hiring?', style: AppText.subtitle),
                            Text('Post jobs on the NidusJob website.',
                                style: AppText.caption),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => launchUrl(
                          Uri.parse('https://nidusjob.com/employer-signup'),
                        ),
                        child: const Text('Visit NidusJob'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
