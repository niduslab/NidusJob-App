import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/referrals/model/referral_model.dart';
import 'package:nidusjob_mobile/src/features/referrals/provider/referral_provider.dart';

const _teal = Color(0xFF004744);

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
        errorText: _touched ? error : null,
        filled: true,
        fillColor: const Color(0xFFF4F6F9),
        suffixIcon: suffix,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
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
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            20 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Request cashout',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'Available balance ${taka(widget.d.balance)}',
                style: TextStyle(fontSize: 13, color: AppColors.grey600),
              ),
              const SizedBox(height: 16),
              const Text(
                'Payout method',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  for (final m in methods)
                    ChoiceChip(
                      label: Text(payoutMethodLabel(m)),
                      selected: _method == m,
                      onSelected: _sending
                          ? null
                          : (_) => setState(() => _method = m),
                      showCheckmark: false,
                      selectedColor: _teal,
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _method == m ? Colors.white : AppColors.grey700,
                      ),
                      backgroundColor: AppColors.grey100,
                      side: BorderSide.none,
                    ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Amount (৳)',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _amount,
                enabled: !_sending,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => setState(() {}),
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
              const SizedBox(height: 12),
              Text(
                '${payoutMethodLabel(_method)} number',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _account,
                enabled: !_sending,
                keyboardType: TextInputType.phone,
                maxLength: 11,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) => setState(() {}),
                decoration: _dec(
                  '01XXXXXXXXX',
                  _accountError,
                ).copyWith(counterText: ''),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _error!,
                    style: TextStyle(fontSize: 12, color: Colors.red.shade700),
                  ),
                ),
              const SizedBox(height: 16),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: _sending ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _teal,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _sending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Request cashout',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'The amount is held from your balance until our team pays it. '
                'You can cancel while it is pending.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: AppColors.grey500),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
