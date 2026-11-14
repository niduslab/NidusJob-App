import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/auth/model/account_options.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/account_options_provider.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/auth/view/login_view.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';

/// Deactivate (take a break) or delete the account — same flow as the web's
/// Settings → Account (`components/dashboard/settings/AccountControls.tsx`).
enum AccountAction { deactivate, delete }

class AccountActionView extends ConsumerStatefulWidget {
  static const routePath = '/settings/account/:action';
  static String location(AccountAction a) => '/settings/account/${a.name}';

  final AccountAction action;
  const AccountActionView({super.key, required this.action});

  @override
  ConsumerState<AccountActionView> createState() => _AccountActionViewState();
}

class _Copy {
  final String header;
  final String title;
  final String button;
  final String reasonQuestion;
  final IconData icon;
  final List<String> points;
  final List<String> reasons;
  const _Copy({
    required this.header,
    required this.title,
    required this.button,
    required this.reasonQuestion,
    required this.icon,
    required this.points,
    required this.reasons,
  });
}

const _copy = {
  AccountAction.deactivate: _Copy(
    header: 'Deactivate account',
    title: 'Deactivate your account?',
    button: 'Deactivate account',
    reasonQuestion: 'Why are you leaving for now?',
    icon: Icons.bedtime_outlined,
    points: [
      "Employers can't find or see your profile.",
      "Emails, job alerts and Nijo's autopilot stop.",
      'Applications you already sent stay with the employers.',
      "Your plan keeps running while you're away.",
      'Come back any time: just sign in and choose Reactivate.',
    ],
    reasons: [
      'I got a job',
      'Taking a break',
      'Too many emails',
      'Privacy',
      'Other',
    ],
  ),
  AccountAction.delete: _Copy(
    header: 'Delete account',
    title: 'Delete your account?',
    button: 'Delete my account',
    reasonQuestion: 'Why are you leaving?',
    icon: Icons.delete_outline_rounded,
    points: [
      "You're signed out everywhere and can't sign in to this account again.",
      'Your profile disappears for employers, and emails and Nijo stop.',
      'You can sign up again later with the same email, as a new account.',
      'NidusJob keeps a record of the account. If you change your mind, '
          'contact support and they can restore it.',
      'Only want a break? Deactivate instead: you can come back on your own.',
    ],
    reasons: [
      'I got a job',
      'Not finding good jobs',
      'Privacy',
      'I have another account',
      'Other',
    ],
  ),
};

class _AccountActionViewState extends ConsumerState<AccountActionView> {
  final _password = TextEditingController();
  final _typed = TextEditingController();
  final _other = TextEditingController();
  String? _reason;
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  bool get _delete => widget.action == AccountAction.delete;
  Color get _tone => _delete ? AppColors.errorText : AppColors.warningText;
  Color get _tint => _delete ? AppColors.errorSoft : AppColors.warningSoft;

  @override
  void dispose() {
    _password.dispose();
    _typed.dispose();
    _other.dispose();
    super.dispose();
  }

  String _word(AccountOptions o) => _delete ? o.deleteWord : o.deactivateWord;

  bool _confirmed(AccountOptions o) => o.hasPassword
      ? _password.text.isNotEmpty
      : _typed.text.trim().toUpperCase() == _word(o);

  Future<void> _submit(AccountOptions o) async {
    if (!_confirmed(o) || _busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final reason = _reason == 'Other'
        ? (_other.text.trim().isEmpty ? 'Other' : _other.text.trim())
        : _reason;
    final confirm = AccountConfirm(
      password: o.hasPassword ? _password.text : null,
      confirmText: o.hasPassword ? null : _typed.text.trim(),
      reason: reason,
    );
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final auth = ref.read(authProvider.notifier);
    final error = _delete
        ? await auth.deleteAccount(confirm)
        : await auth.deactivateAccount(confirm);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _busy = false;
        _error = error;
      });
      return;
    }
    router.go(LoginView.routePath);
    messenger.showSuccessSnackBar(_delete
        ? 'Your account is deleted. Thanks for using NidusJob.'
        : 'Your account is deactivated. Sign in any time to turn it back on.');
  }

  @override
  Widget build(BuildContext context) {
    final c = _copy[widget.action]!;
    final options = ref.watch(accountOptionsProvider);
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppHeader(title: c.header, showBell: false),
      body: switch (options) {
        AsyncValue(:final value?) => _form(c, value),
        AsyncValue(:final error?) when !options.isLoading => AppErrorState(
            message: '$error',
            onRetry: () => ref.invalidate(accountOptionsProvider),
          ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Widget _form(_Copy c, AccountOptions o) {
    final word = _word(o);
    final ready = _confirmed(o) && !_busy;
    final label = AppText.label.copyWith(
        color: AppColors.title, fontWeight: FontWeight.w600);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.s16, AppSpacing.s24, AppSpacing.s16, AppSpacing.s24),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: AppIconTile(c.icon,
                    size: 48, color: _tone, background: _tint),
              ),
              const SizedBox(height: AppSpacing.s12),
              Text(c.title, style: AppText.headline),
              const SizedBox(height: AppSpacing.s16),
              AppCard(
                child: Column(
                  children: [
                    for (final (i, p) in c.points.indexed) ...[
                      if (i > 0) const SizedBox(height: AppSpacing.s8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Icon(Icons.check_circle_outline_rounded,
                                size: 16, color: _tone),
                          ),
                          const SizedBox(width: AppSpacing.s8),
                          Expanded(
                            child: Text(p,
                                style: AppText.label
                                    .copyWith(color: AppColors.body, height: 1.5)),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s24),
              Text.rich(
                TextSpan(children: [
                  TextSpan(text: '${c.reasonQuestion} '),
                  TextSpan(
                    text: '(optional)',
                    style: AppText.label.copyWith(color: AppColors.muted),
                  ),
                ]),
                style: label,
              ),
              const SizedBox(height: AppSpacing.s8),
              Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                children: [
                  for (final r in c.reasons)
                    FilterPill(
                      label: r,
                      selected: _reason == r,
                      onTap: _busy
                          ? () {}
                          : () => setState(() => _reason = _reason == r ? null : r),
                    ),
                ],
              ),
              if (_reason == 'Other') ...[
                const SizedBox(height: AppSpacing.s12),
                TextField(
                  controller: _other,
                  enabled: !_busy,
                  maxLines: 2,
                  maxLength: 400,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'Tell us a little more',
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.s24),
              if (o.hasPassword) ...[
                Text('Enter your password to confirm', style: label),
                const SizedBox(height: AppSpacing.s8),
                TextField(
                  controller: _password,
                  enabled: !_busy,
                  obscureText: _obscure,
                  autocorrect: false,
                  enableSuggestions: false,
                  autofillHints: const [AutofillHints.password],
                  onChanged: (_) => setState(() => _error = null),
                  onSubmitted: (_) => _submit(o),
                  decoration: InputDecoration(
                    hintText: 'Your password',
                    suffixIcon: IconButton(
                      tooltip: _obscure ? 'Show password' : 'Hide password',
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 20,
                        color: AppColors.muted,
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                ),
              ] else ...[
                Text.rich(
                  TextSpan(children: [
                    const TextSpan(text: 'Type '),
                    TextSpan(text: word, style: TextStyle(color: _tone)),
                    const TextSpan(text: ' to confirm'),
                  ]),
                  style: label,
                ),
                const SizedBox(height: AppSpacing.s8),
                TextField(
                  controller: _typed,
                  enabled: !_busy,
                  autocorrect: false,
                  enableSuggestions: false,
                  textCapitalization: TextCapitalization.characters,
                  onChanged: (_) => setState(() => _error = null),
                  onSubmitted: (_) => _submit(o),
                  decoration: InputDecoration(hintText: word),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.s12),
                Semantics(
                  liveRegion: true,
                  child: Text(_error!,
                      style: AppText.label.copyWith(color: AppColors.errorText)),
                ),
              ],
            ],
          ),
        ),
        // Actions stacked full width (like the web on phones) so each label
        // stays on one line: the action, then the safe choice.
        Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s16, AppSpacing.s12, AppSpacing.s16, AppSpacing.s12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: _tone,
                      foregroundColor: AppColors.surface,
                      disabledBackgroundColor: AppColors.sunken,
                      disabledForegroundColor: AppColors.subtle,
                    ),
                    onPressed: ready ? () => _submit(o) : null,
                    child: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: AppColors.muted),
                          )
                        : Text(c.button,
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  OutlinedButton(
                    onPressed: _busy ? null : () => context.pop(),
                    child: const Text('Keep my account',
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
