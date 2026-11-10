import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/referrals/model/referral_model.dart';
import 'package:nidusjob_mobile/src/features/referrals/provider/referral_provider.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';

/// Request a bKash / Nagad cashout (web CashoutModal) — same validation:
/// amount between the program minimum and the balance, 11-digit 01… number.
class CashoutSheet extends ConsumerStatefulWidget {
  final ReferralDashboard d;
  const CashoutSheet({super.key, required this.d});

  /// True when a request was created.
  static Future<bool> show(BuildContext context, ReferralDashboard d) async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CashoutSheet(d: d),
    );
    return ok == true;
  }

  @override
  ConsumerState<CashoutSheet> createState() => _CashoutSheetState();
}

class _CashoutSheetState extends ConsumerState<CashoutSheet> {
  late String _method = widget.d.program.payoutMethods.isNotEmpty
      ? widget.d.program.payoutMethods.first
      : 'bkash';
  final _amount = TextEditingController();
  final _account = TextEditingController();
  bool _touched = false;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _account.dispose();
    super.dispose();
  }

  String? get _amountError {
    final v = double.tryParse(_amount.text.trim());
    final min = widget.d.program.minCashout;
    if (v == null) return 'Enter a valid amount.';
    if (v < min) return 'Minimum cashout is ${taka(min)}.';
    if (v > widget.d.balance) return 'Amount exceeds your available balance.';
    return null;
  }

  String? get _accountError => bdMobile.hasMatch(_account.text.trim())
      ? null
      : 'Enter an 11-digit number starting with 01.';

  Future<void> _submit() async {
    setState(() => _touched = true);
    if (_amountError != null || _accountError != null) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    final r = await ref
        .read(referralRepositoryProvider)
        .requestCashout(
          amount: double.parse(_amount.text.trim()),
          method: _method,
          account: _account.text.trim(),
        );
    if (!mounted) return;
    r.fold(
      (f) => setState(() {
        _sending = false;
        _error = f.message;
      }),
      (_) => Navigator.pop(context, true),
    );
  }

  InputDecoration _dec(String hint, String? error, {Widget? suffix}) =>
      InputDecoration(
        hintText: hint,
        hintStyle: AppText.body.copyWith(color: AppColors.subtle),
        errorText: _touched ? error : null,
        filled: true,
        fillColor: AppColors.surface,
        suffixIcon: suffix,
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
      );

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.s8),
        child: Text(
          text,
          style: AppText.label.copyWith(
            color: AppColors.title,
            fontWeight: FontWeight.w600,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final methods = widget.d.program.payoutMethods.isNotEmpty
        ? widget.d.program.payoutMethods
        : const ['bkash', 'nagad'];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight:
              MediaQuery.sizeOf(context).height * 0.9 -
              MediaQuery.viewInsetsOf(context).bottom,
        ),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.s24,
            AppSpacing.s12,
            AppSpacing.s24,
            AppSpacing.s24 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: AppSheetHandle()),
              const SizedBox(height: AppSpacing.s16),
              Text('Request cashout', style: AppText.title),
              const SizedBox(height: AppSpacing.s4),
              Text(
                'Available balance ${taka(widget.d.balance)}',
                style: AppText.label.copyWith(fontWeight: FontWeight.w400),
              ),
              const SizedBox(height: AppSpacing.s24),
              _label('Payout method'),
              Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                children: [
                  for (final m in methods)
                    FilterPill(
                      label: payoutMethodLabel(m),
                      selected: _method == m,
                      onTap: () {
                        if (!_sending) setState(() => _method = m);
                      },
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.s16),
              _label('Amount (৳)'),
              TextField(
                controller: _amount,
                enabled: !_sending,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => setState(() {}),
                style: AppText.body.copyWith(color: AppColors.title),
                decoration: _dec(
                  'Min ${taka(widget.d.program.minCashout)}',
                  _amountError,
                  suffix: TextButton(
                    onPressed: _sending
                        ? null
                        : () => setState(
                            () => _amount.text = widget.d.balance
                                .toStringAsFixed(2),
                          ),
                    child: const Text('Max'),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.s16),
              _label('${payoutMethodLabel(_method)} number'),
              TextField(
                controller: _account,
                enabled: !_sending,
                keyboardType: TextInputType.phone,
                maxLength: 11,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) => setState(() {}),
                style: AppText.body.copyWith(color: AppColors.title),
                decoration: _dec(
                  '01XXXXXXXXX',
                  _accountError,
                ).copyWith(counterText: ''),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.s8),
                  child: Text(
                    _error!,
                    style: AppText.caption.copyWith(color: AppColors.errorText),
                  ),
                ),
              const SizedBox(height: AppSpacing.s24),
              FilledButton(
                onPressed: _sending ? null : _submit,
                child: _sending
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        // The button is disabled while sending (light
                        // fill), so the spinner is dark, not white.
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.muted,
                        ),
                      )
                    : const Text('Request cashout'),
              ),
              const SizedBox(height: AppSpacing.s8),
              Text(
                'The amount is held from your balance until our team pays it. '
                'You can cancel while it is pending.',
                textAlign: TextAlign.center,
                style: AppText.caption,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
