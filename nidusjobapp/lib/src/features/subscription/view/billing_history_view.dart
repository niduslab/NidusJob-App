import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/offers/view/offer_widgets.dart';
import 'package:nidusjob_mobile/src/features/subscription/model/subscription_model.dart';
import 'package:nidusjob_mobile/src/features/subscription/provider/subscription_provider.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';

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
    void retry() => ref.read(billingHistoryProvider.notifier).refresh();

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: const AppHeader(title: 'Billing history', showBell: false),
      body: async.when(
        loading: () => const _BillingSkeleton(),
        error: (err, _) => AppErrorState(message: err.toString(), onRetry: retry),
        data: (model) {
          if (model == null) {
            return AppErrorState(
              message: "We couldn't load your billing history. Check your "
                  'connection and try again.',
              onRetry: retry,
            );
          }
          return _buildContent(model);
        },
      ),
    );
  }

  Widget _buildContent(BillingHistoryModel model) {
    if (model.payments.isEmpty && model.transactions.isEmpty) {
      return const AppEmptyState(
        icon: Icons.receipt_long_outlined,
        title: 'No payments yet',
        message: 'Your receipts and plan changes will show up here.',
      );
    }
    return ListView(
      padding: EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s16,
          AppSpacing.s16, AppSpacing.s32 + MediaQuery.paddingOf(context).bottom),
      children: [
        // ── Payment Records ──────────────────────────────────────────────
        const _SectionLabel('Payments'),
        if (model.payments.isEmpty)
          const _EmptyCard(message: 'No payments yet.')
        else
          _Card(
            children: [
              for (final (i, payment) in model.payments.indexed) ...[
                if (i != 0) const Divider(height: 1, indent: _kRowIndent),
                _PaymentTile(payment: payment),
              ],
            ],
          ),
        const SizedBox(height: AppSpacing.s24),

        // ── Subscription Activity ─────────────────────────────────────────
        const _SectionLabel('Plan activity'),
        if (model.transactions.isEmpty)
          const _EmptyCard(message: 'No plan changes yet.')
        else
          _Card(
            children: [
              for (final (i, tx) in model.transactions.indexed) ...[
                if (i != 0) const Divider(height: 1, indent: _kRowIndent),
                _TransactionTile(tx: tx),
              ],
            ],
          ),
      ],
    );
  }
}

/// Row text start (padding + 40px tile + gap): dividers start here.
const double _kRowIndent = AppSpacing.s16 + 40 + AppSpacing.s12;

String _money(String raw) {
  final v = double.tryParse(raw);
  return v == null ? '৳$raw' : taka(v);
}

// ── Payment Tile ──────────────────────────────────────────────────────────────

/// Gateway status → chip. "VALID" reads "Paid"; failures are errors.
(String, AppTone) _paymentStatus(String raw) {
  final s = raw.toUpperCase();
  if (s == 'VALID' || s == 'VALIDATED' || s == 'SUCCESS' || s == 'COMPLETED') {
    return ('Paid', AppTone.success);
  }
  if (s == 'PENDING' || s == 'PROCESSING') return ('Pending', AppTone.warning);
  if (s == 'FAILED' || s == 'CANCELLED' || s == 'INVALID' || s == 'EXPIRED' ||
      s == 'UNATTEMPTED') {
    return (_sentence(raw), AppTone.error);
  }
  return (_sentence(raw), AppTone.neutral);
}

String _sentence(String raw) {
  final t = raw.replaceAll('_', ' ').trim().toLowerCase();
  return t.isEmpty ? '' : '${t[0].toUpperCase()}${t.substring(1)}';
}

class _PaymentTile extends StatelessWidget {
  final PaymentRecordModel payment;
  const _PaymentTile({required this.payment});

  @override
  Widget build(BuildContext context) {
    final (label, tone) = _paymentStatus(payment.status);
    final failed = tone == AppTone.error;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIconTile(
            failed ? Icons.error_outline_rounded : Icons.receipt_long_outlined,
            color: failed ? AppColors.errorText : AppColors.brand950,
            background: failed ? AppColors.errorSoft : AppColors.sunken,
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _sentence(payment.paymentPurpose),
                  style: AppText.body.copyWith(
                      color: AppColors.title, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 2),
                Text(
                  '${_fmtDate(payment.createdAt)}${payment.cardIssuer != null ? ' · ${payment.cardIssuer}' : ''}',
                  style: AppText.caption,
                ),
                if (payment.tranId.isNotEmpty)
                  Text(
                    'ID ${payment.tranId}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption,
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.s8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(_money(payment.amount), style: AppText.subtitle),
              const SizedBox(height: AppSpacing.s4),
              if (label.isNotEmpty) AppStatusChip(label: label, tone: tone),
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
    final credit = double.tryParse(tx.prorationCredit) ?? 0;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppIconTile(Icons.swap_horiz_rounded),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.transactionTypeDisplay,
                  style: AppText.body.copyWith(
                      color: AppColors.title, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 2),
                Text(
                  tx.fromPlanDisplay != null
                      ? '${tx.fromPlanDisplay} → ${tx.toPlanDisplay}'
                      : tx.toPlanDisplay,
                  style: AppText.label,
                ),
                Text(_fmtDate(tx.createdAt), style: AppText.caption),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.s8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(_money(tx.amount), style: AppText.subtitle),
              if (credit > 0)
                Text(
                  'Credit ${taka(credit)}',
                  style: AppText.caption.copyWith(
                      color: AppColors.successText,
                      fontWeight: FontWeight.w600),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Shared widgets ────────────────────────────────────────────────────────────

/// Tiny uppercase eyebrow above a group (`micro`, the one place for caps).
class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: AppSpacing.s4, bottom: AppSpacing.s8),
      child: Text(
        text.toUpperCase(),
        style: AppText.micro.copyWith(letterSpacing: 0.6),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final List<Widget> children;
  const _Card({required this.children});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: null,
      child: Column(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final String message;
  const _EmptyCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.s24),
      child: Center(child: Text(message, style: AppText.body)),
    );
  }
}

class _BillingSkeleton extends StatelessWidget {
  const _BillingSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget row() => const Padding(
          padding: EdgeInsets.all(AppSpacing.s16),
          child: Row(
            children: [
              SkeletonBox(width: 40, height: 40),
              SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 140, height: 14),
                    SizedBox(height: AppSpacing.s8),
                    SkeletonBox(width: 100, height: 12),
                  ],
                ),
              ),
              SkeletonBox(width: 56, height: 16),
            ],
          ),
        );
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.s16),
      children: [
        const SkeletonBox(width: 72, height: 10),
        const SizedBox(height: AppSpacing.s8),
        AppCard(padding: null, child: Column(children: [row(), row(), row()])),
      ],
    );
  }
}

/// "8 Nov 2026".
String _fmtDate(DateTime dt) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
}
