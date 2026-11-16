import 'package:country_picker/country_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/experiment/auto_login_post_otp/redacted_string.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/auth/view/auth_widgets.dart';
import 'package:nidusjob_mobile/src/features/auth/view/otp_view.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/features/auth/view/password_rules.dart';
import 'package:nidusjob_mobile/src/features/legal/view/privacy_policy_view.dart';
import 'package:nidusjob_mobile/src/features/legal/view/terms_view.dart';

class SignupView extends ConsumerStatefulWidget {
  const SignupView({super.key});

  static const routePath = '/signup';

  @override
  ConsumerState<SignupView> createState() => _SignupViewState();
}

class _SignupViewState extends ConsumerState<SignupView> {
  // Same fields as the web sign-up (all required): full name, email,
  // phone, password, confirm password, terms.
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  // Optional, app-only. The web reads the code from the invite link
  // (`?referral=`); the app can't, so it is typed in (Refer & Earn).
  final _referralController = TextEditingController();

  final _fullNameFocusNode = FocusNode();
  final _phoneFocusNode = FocusNode();
  final _emailFocusNode = FocusNode();
  final _referralFocusNode = FocusNode();
  final _passwordFocusNode = FocusNode();
  final _confirmFocusNode = FocusNode();

  bool _passwordVisible = false;
  bool _confirmVisible = false;
  bool _agreed = false;
  // Most people have no code, so the field stays hidden until asked for.
  bool _showReferral = false;
  bool _loading = false;
  bool _googleLoading = false;
  bool _linkedInLoading = false;

  Country _selectedCountry = Country(
    phoneCode: '880',
    countryCode: 'BD',
    e164Sc: 0,
    geographic: true,
    level: 1,
    name: 'Bangladesh',
    example: '01812345678',
    displayName: 'Bangladesh (BD) [+880]',
    displayNameNoCountryCode: 'Bangladesh (BD)',
    e164Key: '880-BD-0',
  );

  bool get _hasMinLength => _passwordController.text.length >= 6;
  bool get _hasUppercase => _passwordController.text.contains(RegExp(r'[A-Z]'));
  bool get _hasLowercase => _passwordController.text.contains(RegExp(r'[a-z]'));
  bool get _hasNumber => _passwordController.text.contains(RegExp(r'[0-9]'));
  bool get _passwordValid =>
      _hasMinLength && _hasUppercase && _hasLowercase && _hasNumber;

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(() => setState(() {}));
    for (final fn in [
      _fullNameFocusNode,
      _phoneFocusNode,
      _emailFocusNode,
      _passwordFocusNode,
      _confirmFocusNode,
      _referralFocusNode,
    ]) {
      fn.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _referralController.dispose();
    _referralFocusNode.dispose();
    _fullNameFocusNode.dispose();
    _phoneFocusNode.dispose();
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    _confirmFocusNode.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_agreed) {
      context.showErrorSnackBar(
        'Please agree to the Terms & Conditions and Privacy Policy',
      );
      return;
    }

    final fullName = _fullNameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirm = _confirmController.text;
    final rawPhone = _phoneController.text.trim();
    final phone = '+${_selectedCountry.phoneCode}$rawPhone';

    if (fullName.isEmpty ||
        email.isEmpty ||
        rawPhone.isEmpty ||
        password.isEmpty ||
        confirm.isEmpty) {
      context.showErrorSnackBar('Please fill in all required fields');
      return;
    }
    if (password != confirm) {
      context.showErrorSnackBar('Passwords do not match');
      return;
    }

    setState(() => _loading = true);

    final error = await ref
        .read(authProvider.notifier)
        .register(
          email: email,
          password: password,
          passwordConfirm: confirm,
          fullName: fullName,
          phoneNumber: phone,
          referralCode: _referralController.text.trim().isEmpty
              ? null
              : _referralController.text.trim(),
        );

    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      context.showErrorSnackBar(error);
      return;
    }

    context.pushReplacement(
      OtpView.routePath,
      extra: OtpArgs(
        email: email,
        purpose: 'registration',
        // EXPERIMENT: auto_login_post_otp
        credentials: RedactedString(_passwordController.text),
        // END EXPERIMENT
      ),
    );
  }

  Future<void> _loginWithGoogle() async {
    setState(() => _googleLoading = true);
    final error = await ref.read(authProvider.notifier).loginWithGoogle();
    if (!mounted) return;
    setState(() => _googleLoading = false);
    if (error != null) context.showErrorSnackBar(error);
  }

  Future<void> _loginWithLinkedIn() async {
    setState(() => _linkedInLoading = true);
    final error = await ref.read(authProvider.notifier).loginWithLinkedIn();
    if (!mounted) return;
    setState(() => _linkedInLoading = false);
    if (error != null) context.showErrorSnackBar(error);
  }

  @override
  Widget build(BuildContext context) {
    final linkStyle = AppText.label.copyWith(
      color: AppColors.brand700,
      fontWeight: FontWeight.w600,
      decoration: TextDecoration.underline,
      decorationColor: AppColors.brand700,
    );
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.title),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.s24,
            0,
            AppSpacing.s24,
            AppSpacing.s16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AuthHeading(
                title: 'Create your job seeker account',
                subtitle:
                    'Start building your profile and get matched with better opportunities.',
              ),
              const SizedBox(height: AppSpacing.s16),

              const AuthLabel('Full name'),
              AuthTextField(
                controller: _fullNameController,
                focusNode: _fullNameFocusNode,
                hint: 'Enter your full name',
                icon: Icons.person_outline_rounded,
              ),
              const SizedBox(height: AppSpacing.s12),

              const AuthLabel('Email address'),
              AuthTextField(
                controller: _emailController,
                focusNode: _emailFocusNode,
                hint: 'Enter your email address',
                icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: AppSpacing.s12),

              const AuthLabel('Phone number'),
              _buildPhoneField(),
              const SizedBox(height: AppSpacing.s12),

              const AuthLabel('Password'),
              AuthTextField(
                controller: _passwordController,
                focusNode: _passwordFocusNode,
                hint: 'Create a password',
                icon: Icons.lock_outline_rounded,
                obscureText: !_passwordVisible,
                suffix: PasswordVisibilityButton(
                  visible: _passwordVisible,
                  onPressed: () =>
                      setState(() => _passwordVisible = !_passwordVisible),
                ),
              ),
              const SizedBox(height: AppSpacing.s8),
              PasswordRules(
                hasMinLength: _hasMinLength,
                hasUppercase: _hasUppercase,
                hasLowercase: _hasLowercase,
                hasNumber: _hasNumber,
                show: _passwordController.text.isNotEmpty,
              ),
              const SizedBox(height: AppSpacing.s4),

              const AuthLabel('Confirm password'),
              AuthTextField(
                controller: _confirmController,
                focusNode: _confirmFocusNode,
                hint: 'Re-enter your password',
                icon: Icons.lock_outline_rounded,
                obscureText: !_confirmVisible,
                suffix: PasswordVisibilityButton(
                  visible: _confirmVisible,
                  onPressed: () =>
                      setState(() => _confirmVisible = !_confirmVisible),
                ),
              ),

              if (_showReferral) ...[
                const SizedBox(height: AppSpacing.s12),
                const AuthLabel('Referral code'),
                AuthTextField(
                  controller: _referralController,
                  focusNode: _referralFocusNode,
                  hint: 'Enter the code you were given',
                  icon: Icons.card_giftcard_rounded,
                ),
                const SizedBox(height: AppSpacing.s8),
              ] else
                TextButton(
                  onPressed: () {
                    setState(() => _showReferral = true);
                    _referralFocusNode.requestFocus();
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s4,
                    ),
                    minimumSize: const Size(0, 40),
                  ),
                  child: const Text('Have a referral code?'),
                ),

              // Terms agreement: the whole row toggles the checkbox.
              InkWell(
                onTap: () => setState(() => _agreed = !_agreed),
                borderRadius: AppRadius.smAll,
                child: Row(
                  children: [
                    SizedBox(
                      width: 32,
                      height: 32,
                      child: Checkbox(
                        value: _agreed,
                        onChanged: (v) => setState(() => _agreed = v ?? false),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          style: AppText.label,
                          children: [
                            const TextSpan(text: 'I agree to the '),
                            WidgetSpan(
                              alignment: PlaceholderAlignment.baseline,
                              baseline: TextBaseline.alphabetic,
                              child: GestureDetector(
                                onTap: () => context.push(TermsView.routePath),
                                child: Text(
                                  'Terms & Conditions',
                                  style: linkStyle,
                                ),
                              ),
                            ),
                            const TextSpan(text: ' and '),
                            WidgetSpan(
                              alignment: PlaceholderAlignment.baseline,
                              baseline: TextBaseline.alphabetic,
                              child: GestureDetector(
                                onTap: () =>
                                    context.push(PrivacyPolicyView.routePath),
                                child: Text('Privacy Policy', style: linkStyle),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s16),

              AuthPrimaryButton(
                label: 'Sign up',
                loading: _loading,
                onPressed: _agreed && _passwordValid ? _register : null,
              ),
              const SizedBox(height: AppSpacing.s16),
              const AuthOrDivider(label: 'Or sign up faster with'),
              const SizedBox(height: AppSpacing.s16),
              AuthSocialButtons(
                googleLoading: _googleLoading,
                linkedInLoading: _linkedInLoading,
                onGoogle: _loginWithGoogle,
                onLinkedIn: _loginWithLinkedIn,
              ),
              const SizedBox(height: AppSpacing.s8),
              AuthFooterLink(
                question: 'Already have an account?',
                action: 'Sign in',
                onTap: () => context.pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhoneField() {
    return TextField(
      controller: _phoneController,
      focusNode: _phoneFocusNode,
      keyboardType: TextInputType.phone,
      textInputAction: TextInputAction.next,
      style: AppText.body.copyWith(color: AppColors.title),
      decoration: authInputDecoration(
        hint: 'Enter your phone number',
        prefix: InkWell(
          onTap: () {
            showCountryPicker(
              context: context,
              showPhoneCode: true,
              countryListTheme: CountryListThemeData(
                backgroundColor: AppColors.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.lg),
                ),
                textStyle: AppText.body.copyWith(color: AppColors.title),
                inputDecoration: authInputDecoration(
                  hint: 'Search country',
                  icon: Icons.search_rounded,
                ),
              ),
              onSelect: (country) => setState(() => _selectedCountry = country),
            );
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.s12,
              AppSpacing.s12,
              AppSpacing.s4,
              AppSpacing.s12,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_selectedCountry.flagEmoji, style: AppText.title),
                const SizedBox(width: AppSpacing.s4),
                Text(
                  '+${_selectedCountry.phoneCode}',
                  style: AppText.label.copyWith(
                    color: AppColors.title,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Icon(
                  Icons.arrow_drop_down_rounded,
                  size: 20,
                  color: AppColors.muted,
                ),
                Container(
                  width: 1,
                  height: 24,
                  margin: const EdgeInsets.only(left: AppSpacing.s4),
                  color: AppColors.border,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
