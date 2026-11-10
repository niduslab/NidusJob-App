import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/experiment/auto_login_post_otp/redacted_string.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/auth/view/auth_widgets.dart';
import 'package:nidusjob_mobile/src/features/auth/view/login_view.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/features/auth/view/reset_password_view.dart';

class OtpArgs {
  final String email;
  final String purpose;
  // EXPERIMENT: auto_login_post_otp
  final RedactedString? credentials;
  const OtpArgs({required this.email, required this.purpose, this.credentials});
}

class OtpView extends ConsumerStatefulWidget {
  const OtpView({super.key, required this.args});

  static const routePath = '/otp';

  final OtpArgs args;

  @override
  ConsumerState<OtpView> createState() => _OtpViewState();
}

class _OtpViewState extends ConsumerState<OtpView> {
  final List<TextEditingController> _controllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  Timer? _timer;
  int _remainingSeconds = 120;
  bool _loading = false;
  bool _resendLoading = false;

  @override
  void initState() {
    super.initState();
    for (final fn in _focusNodes) {
      fn.addListener(() => setState(() {}));
    }
    _startTimer();
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final fn in _focusNodes) {
      fn.dispose();
    }
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_remainingSeconds > 0) {
        setState(() => _remainingSeconds--);
      } else {
        t.cancel();
      }
    });
  }

  String _formatTime(int s) {
    final m = s ~/ 60;
    final sec = s % 60;
    return '${m.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
  }

  void _onDigitChanged(String value, int index) {
    if (value.length == 1 && index < 5) {
      _focusNodes[index + 1].requestFocus();
    } else if (value.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
  }

  Future<void> _resend() async {
    if (_resendLoading) return;
    setState(() {
      _resendLoading = true;
      for (final c in _controllers) {
        c.clear();
      }
    });

    String? error;
    if (widget.args.purpose == 'password_reset') {
      error = await ref
          .read(authProvider.notifier)
          .forgotPassword(email: widget.args.email);
    } else {
      error = await ref.read(authProvider.notifier).resendOtp(
        email: widget.args.email,
        purpose: widget.args.purpose,
      );
    }

    if (!mounted) return;
    setState(() {
      _resendLoading = false;
      _remainingSeconds = 120;
    });
    _startTimer();
    _focusNodes[0].requestFocus();

    if (error != null) {
      context.showErrorSnackBar(error);
    } else {
      context.showSuccessSnackBar('OTP resent to ${widget.args.email}');
    }
  }

  Future<void> _pasteOtp() async {
    final data = await Clipboard.getData('text/plain');
    final text = data?.text?.trim() ?? '';
    final digits = text.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 6) {
      for (var i = 0; i < 6; i++) {
        _controllers[i].text = digits[i];
      }
      _focusNodes[5].requestFocus();
      setState(() {});
    }
  }

  Future<void> _submit() async {
    final otp = _controllers.map((c) => c.text).join();
    if (otp.length != 6) {
      context.showErrorSnackBar('Please enter the 6-digit OTP');
      return;
    }

    setState(() => _loading = true);
    final result = await ref.read(authProvider.notifier).verifyOtp(
      email: widget.args.email,
      otp: otp,
      purpose: widget.args.purpose,
    );
    if (!mounted) return;

    if (result.error != null) {
      setState(() => _loading = false);
      context.showErrorSnackBar(result.error!);
      return;
    }

    if (widget.args.purpose == 'registration') {
      // EXPERIMENT: auto_login_post_otp — use saved credentials to skip
      // the manual re-login step. Remove when backend issues a token on
      // successful OTP verification. See lib/experiment/auto_login_post_otp/README.md
      final creds = widget.args.credentials;
      if (creds != null) {
        final loginResult = await ref.read(authProvider.notifier).login(
          email: widget.args.email,
          password: creds.value,
          // creds.value read once; object goes out of scope after this block
        );
        if (!mounted) return;
        if (loginResult.error != null) {
          // Auto-login failed — fall back to manual login gracefully
          setState(() => _loading = false);
          context.go(LoginView.routePath);
        }
        // On success: authProvider state → AsyncData(user), router redirects
        // automatically to FeedView. No explicit navigation needed.
        return;
      }
      // END EXPERIMENT

      setState(() => _loading = false);
      context.showSuccessSnackBar('Email verified! Please log in.');
      context.go(LoginView.routePath);
    } else {
      setState(() => _loading = false);
      final data = result.data ?? {};
      final resetToken =
          (data['data'] as Map<String, dynamic>?)?['reset_token'] as String? ??
          data['reset_token'] as String? ??
          '';
      context.go(
        ResetPasswordView.routePath,
        extra: ResetPasswordArgs(
          email: widget.args.email,
          resetToken: resetToken,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final expired = _remainingSeconds == 0;
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.s24, AppSpacing.s16, AppSpacing.s24, AppSpacing.s32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AuthBackButton(onPressed: () => context.pop()),
              const SizedBox(height: AppSpacing.s24),
              const AuthLogo(),
              const SizedBox(height: AppSpacing.s32),
              AuthHeading(
                title: 'Enter your code',
                subtitle:
                    'Enter the 6-digit code sent to ${widget.args.email}',
              ),
              const SizedBox(height: AppSpacing.s32),

              // 6-box OTP input
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(6, (i) {
                  final focused = _focusNodes[i].hasFocus;
                  return AnimatedContainer(
                    duration: AppMotion.fast,
                    width: 46,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadius.mdAll,
                      border: Border.all(
                        color: focused
                            ? AppColors.brand600
                            : AppColors.borderStrong,
                        width: focused ? 2 : 1,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: TextField(
                      controller: _controllers[i],
                      focusNode: _focusNodes[i],
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      maxLength: 1,
                      style: AppText.title,
                      decoration: const InputDecoration(
                        counterText: '',
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                      onChanged: (v) => _onDigitChanged(v, i),
                    ),
                  );
                }),
              ),
              const SizedBox(height: AppSpacing.s16),

              // Timer + resend
              Row(
                children: [
                  Expanded(
                    child: Text(
                      expired
                          ? 'The code has expired.'
                          : 'Code expires in ${_formatTime(_remainingSeconds)}',
                      style: AppText.label.copyWith(
                        color: expired ? AppColors.errorText : AppColors.muted,
                      ),
                    ),
                  ),
                  if (expired)
                    _resendLoading
                        ? const Padding(
                            padding: EdgeInsets.all(AppSpacing.s12),
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.brand600,
                              ),
                            ),
                          )
                        : TextButton(
                            onPressed: _resend,
                            child: const Text('Resend code'),
                          ),
                ],
              ),
              const SizedBox(height: AppSpacing.s24),

              AuthPrimaryButton(
                label: 'Verify code',
                loading: _loading,
                onPressed: _submit,
              ),
              const SizedBox(height: AppSpacing.s8),
              Center(
                child: TextButton.icon(
                  onPressed: _pasteOtp,
                  icon: const Icon(Icons.content_paste_rounded, size: 18),
                  label: const Text('Paste code'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
