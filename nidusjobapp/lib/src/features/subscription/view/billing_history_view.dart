import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/subscription/model/subscription_model.dart';
import 'package:nidusjob_mobile/src/features/subscription/provider/subscription_provider.dart';

class BillingHistoryView extends ConsumerStatefulWidget {
  static const routePath = '/settings/billing';

  const BillingHistoryView({super.key});

  @override
  ConsumerState<BillingHistoryView> createState() => _BillingHistoryViewState();
}

class _BillingHistoryViewState extends ConsumerState<BillingHistoryView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(billingHistoryProvider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(billingHistoryProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        title: const Text(
          'Billing History',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: async.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (err, _) => _ErrorBody(
          message: err.toString(),
          onRetry: () =>
              ref.read(billingHistoryProvider.notifier).refresh(),
        ),
        data: (model) {
          if (model == null) {
            return _ErrorBody(
              message: 'Could not load billing history.',
              onRetry: () =>
                  ref.read(billingHistoryProvider.notifier).refresh(),
            );
          }
          return _buildContent(model);
        },
      ),
    );
  }

  Widget _buildContent(BillingHistoryModel model) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      children: [
        // ── Payment Records ──────────────────────────────────────────────
        _SectionLabel('Payment Records'),
        if (model.payments.isEmpty)
          _EmptyCard(message: 'No payment records found.')
        else
          _Card(
            children: model.payments
                .asMap()
                .entries
                .map((entry) {
                  final i = entry.key;
                  final payment = entry.value;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (i != 0) const Divider(height: 1, indent: 16),
                      _PaymentTile(payment: payment),
                    ],
                  );
                })
                .toList(),
          ),
        const SizedBox(height: 20),

        // ── Subscription Activity ─────────────────────────────────────────
        _SectionLabel('Plan Activity'),
        if (model.transactions.isEmpty)
          _EmptyCard(message: 'No subscription activity yet.')
        else
          _Card(
            children: model.transactions
                .asMap()
                .entries
                .map((entry) {
                  final i = entry.key;
                  final tx = entry.value;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (i != 0) const Divider(height: 1, indent: 16),
                      _TransactionTile(tx: tx),
                    ],
                  );
                })
                .toList(),
          ),
      ],
    );
  }
}

// ── Payment Tile ──────────────────────────────────────────────────────────────

class _PaymentTile extends StatelessWidget {
  final PaymentRecordModel payment;
  const _PaymentTile({required this.payment});

  @override
  Widget build(BuildContext context) {
    final isValid = payment.status.toUpperCase() == 'VALID';
    final statusColor = isValid ? AppColors.primary : AppColors.error;
    final statusBg = isValid ? AppColors.background : AppColors.errorSurface;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: statusBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isValid ? Icons.receipt_long_outlined : Icons.error_outline,
              size: 20,
              color: statusColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _fmtPurpose(payment.paymentPurpose),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${_fmtDate(payment.createdAt)}${payment.cardIssuer != null ? ' · ${payment.cardIssuer}' : ''}',
                  style: TextStyle(fontSize: 12, color: AppColors.grey500),
                ),
                if (payment.tranId.isNotEmpty)
                  Text(
                    'ID: ${payment.tranId}',
                    style: TextStyle(fontSize: 11, color: AppColors.grey400),
                  ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '\$${payment.amount}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.black87,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  payment.status,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Transaction Tile ──────────────────────────────────────────────────────────

class _TransactionTile extends StatelessWidget {
  final SubscriptionTransactionModel tx;
  const _TransactionTile({required this.tx});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.swap_horiz_rounded,
                size: 20, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.transactionTypeDisplay,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                if (tx.fromPlanDisplay != null)
                  Text(
                    '${tx.fromPlanDisplay} → ${tx.toPlanDisplay}',
                    style:
                        TextStyle(fontSize: 12, color: AppColors.grey500),
                  )
                else
                  Text(
                    tx.toPlanDisplay,
                    style:
                        TextStyle(fontSize: 12, color: AppColors.grey500),
                  ),
                Text(
                  _fmtDate(tx.createdAt),
                  style:
                      TextStyle(fontSize: 11, color: AppColors.grey400),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '\$${tx.amount}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.black87,
                ),
              ),
              if (double.tryParse(tx.prorationCredit) != null &&
                  double.parse(tx.prorationCredit) > 0)
                Text(
                  'Credit: \$${tx.prorationCredit}',
                  style: TextStyle(
                      fontSize: 11, color: AppColors.primary),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Shared widgets ────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.grey500,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final List<Widget> children;
  const _Card({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final String message;
  const _EmptyCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Center(
        child: Text(
          message,
          style: TextStyle(fontSize: 14, color: AppColors.grey500),
        ),
      ),
    );
  }
}

class _ErrorBody extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorBody({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded,
                size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(message,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 14, color: Colors.black54)),
            const SizedBox(height: 16),
            TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

String _fmtDate(DateTime dt) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
}

String _fmtPurpose(String raw) => raw
    .replaceAll('_', ' ')
    .split(' ')
    .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
    .join(' ');
