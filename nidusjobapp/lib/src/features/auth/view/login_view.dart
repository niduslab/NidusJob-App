import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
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
  // Shown under the fields, like the web ("Email is required").
  String? _emailError;
  String? _passwordError;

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

    setState(() {
      _emailError = email.isEmpty ? 'Email is required' : null;
      _passwordError = password.isEmpty ? 'Password is required' : null;
    });
    if (_emailError != null || _passwordError != null) return;

    final messenger = ScaffoldMessenger.of(context);
    setState(() => _loading = true);
    final result = await ref
        .read(authProvider.notifier)
        .login(email: email, password: password);
    if (!mounted) return;
    setState(() => _loading = false);

    if (result.error == null) return; // router redirect handles success

    // The owner deactivated this account: offer to turn it back on.
    if (result.code == 'ACCOUNT_DEACTIVATED' &&
        result.reactivationToken != null) {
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
    String token,
    String email,
    String password,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Center(
          child: AppIconTile(Icons.wb_twilight_rounded, size: 48),
        ),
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
    final error = await ref
        .read(authProvider.notifier)
        .reactivateAndLogin(token: token, email: email, password: password);
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null) {
      messenger.showErrorSnackBar("Couldn't reactivate: $error");
    } else {
      messenger.showSuccessSnackBar(
        'Welcome back! Your account is active again.',
      );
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
          // Fills the screen when it fits (employer line pinned to the
          // bottom, no dead gap) and scrolls on short screens / keyboard.
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s24,
                  AppSpacing.s16,
                  AppSpacing.s24,
                  AppSpacing.s8,
                ),
                sliver: SliverFillRemaining(
                  hasScrollBody: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AuthLogo(height: 32),
                      const SizedBox(height: AppSpacing.s24),
                      const AuthHeading(title: 'Welcome to NidusJob'),
                      const SizedBox(height: AppSpacing.s24),

                      const AuthLabel('Email'),
                      AuthTextField(
                        controller: _emailController,
                        focusNode: _emailFocusNode,
                        hint: 'Enter your email',
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        errorText: _emailError,
                        onChanged: (_) {
                          if (_emailError != null) {
                            setState(() => _emailError = null);
                          }
                        },
                      ),
                      const SizedBox(height: AppSpacing.s12),

                      const AuthLabel('Password'),
                      AuthTextField(
                        controller: _passwordController,
                        focusNode: _passwordFocusNode,
                        hint: 'Enter your password',
                        obscureText: !_isPasswordVisible,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _login(),
                        errorText: _passwordError,
                        onChanged: (_) {
                          if (_passwordError != null) {
                            setState(() => _passwordError = null);
                          }
                        },
                        suffix: PasswordVisibilityButton(
                          visible: _isPasswordVisible,
                          onPressed: () => setState(
                            () => _isPasswordVisible = !_isPasswordVisible,
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () =>
                              context.push(ForgotPasswordView.routePath),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.s4,
                            ),
                            minimumSize: const Size(0, 40),
                          ),
                          child: const Text('Forgot password'),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s8),

                      AuthPrimaryButton(
                        label: 'Sign in',
                        loading: _loading,
                        onPressed: _login,
                      ),
                      const SizedBox(height: AppSpacing.s24),

                      const AuthOrDivider(label: 'or continue with social'),
                      const SizedBox(height: AppSpacing.s16),
                      AuthSocialButtons(
                        googleLoading: _googleLoading,
                        linkedInLoading: _linkedInLoading,
                        onGoogle: _loginWithGoogle,
                        onLinkedIn: _loginWithLinkedIn,
                      ),
                      const SizedBox(height: AppSpacing.s16),
                      AuthFooterLink(
                        question: 'New to NidusJob?',
                        action: 'Create account',
                        onTap: () => context.push(SignupView.routePath),
                      ),

                      // Pushes the employer line to the bottom when the
                      // screen is taller than the form.
                      const Spacer(),
                      const SizedBox(height: AppSpacing.s16),

                      // Employers sign up on the web.
                      AuthFooterLink(
                        question: 'Hiring?',
                        action: 'Post jobs on nidusjob.com',
                        onTap: () => launchUrl(
                          Uri.parse('https://nidusjob.com/employer-signup'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
