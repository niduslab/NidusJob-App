import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/auth/view/login_view.dart';
import 'package:nidusjob_mobile/src/features/auth/view/reset_password_view.dart';

class OtpArgs {
  final String email;
  final String purpose;
  const OtpArgs({required this.email, required this.purpose});
}

class OtpView extends ConsumerStatefulWidget {
  const OtpView({super.key, required this.args});

  static const routePath = '/otp';

  final OtpArgs args;

  @override
  ConsumerState<OtpView> createState() => _OtpViewState();
}

class _OtpViewState extends ConsumerState<OtpView> {
  final _otpController = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final otp = _otpController.text.trim();
    if (otp.length != 6) {
      _showError('Please enter the 6-digit OTP');
      return;
    }
    setState(() => _loading = true);

    final result = await ref.read(authProvider.notifier).verifyOtp(
      email: widget.args.email,
      otp: otp,
      purpose: widget.args.purpose,
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (result.error != null) {
      _showError(result.error!);
      return;
    }

    if (widget.args.purpose == 'registration') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email verified! Please log in.')),
      );
      context.go(LoginView.routePath);
    } else {
      // password_reset — extract reset_token from response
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

  void _showError(String msg) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verify Email'), centerTitle: true),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Enter OTP',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'A 6-digit code was sent to ${widget.args.email}',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600),
              ),
              const SizedBox(height: 32),
              TextField(
                controller: _otpController,
                keyboardType: TextInputType.number,
                maxLength: 6,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  letterSpacing: 8,
                  fontWeight: FontWeight.bold,
                ),
                decoration: const InputDecoration(
                  hintText: '------',
                  counterText: '',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _loading ? null : _submit,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Verify'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
