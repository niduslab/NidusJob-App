import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/subscription/model/subscription_model.dart';
import 'package:nidusjob_mobile/src/features/subscription/provider/subscription_provider.dart';
import 'package:nidusjob_mobile/src/features/subscription/repository/subscription_repository.dart';
import 'package:nidusjob_mobile/src/features/subscription/service/sslcommerz_service.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/network/types.dart';

/// Shared SSLCOMMERZ Path A checkout engine: initiate → zero-cost branch →
/// native SDK → server-side `verify` (backoff poll) → refresh subscription.
///
/// Mixed into any `ConsumerState` that needs to charge (PlansView per-job path,
/// CheckoutView). `checkoutBusy` guards double-taps and disables buy buttons.
mixin SslCheckoutMixin<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  bool _checkoutBusy = false;
  bool get checkoutBusy => _checkoutBusy;

  SubscriptionRepository get checkoutRepo =>
      SubscriptionRepository(dio: ref.read(dioProvider));

  /// Returns true when the purchase activated (or is confirmed pending).
  /// Handles user-cancel silently (returns false, no error shown).
  Future<bool> runCheckout(
    FutureEither<PaymentSessionModel> Function() initiate, {
    required String successMsg,
  }) async {
    if (_checkoutBusy) return false;
    setState(() => _checkoutBusy = true);
    try {
      final result = await initiate();
      if (!mounted) return false;

      final session = result.fold(
        (f) {
          checkoutSnack(f.message);
          return null;
        },
        (s) => s,
      );
      if (session == null) return false;

      // Free plan / scheduled downgrade / 100%-coupon — already activated.
      if (!session.requiresPayment) {
        ref.read(subscriptionProvider.notifier).refresh();
        checkoutSnack(session.message ?? successMsg, success: true);
        return true;
      }

      final outcome = await SslcommerzService.pay(
        session,
        ipnUrl: checkoutRepo.ipnUrl,
      );
      if (!mounted) return false;

      switch (outcome) {
        case SslcPaymentOutcome.valid:
          return await _confirmActivation(session.tranId, successMsg);
        case SslcPaymentOutcome.cancelled:
          return false; // user backed out — no error snackbar
        case SslcPaymentOutcome.failed:
        case SslcPaymentOutcome.error:
          checkoutSnack('Payment failed. Please try again.');
          return false;
      }
    } finally {
      if (mounted) setState(() => _checkoutBusy = false);
    }
  }

  /// Confirms activation via `verify` — the SDK's success is NOT trusted alone
  /// (the IPN activates server-side and may not have landed yet). Polls with
  /// backoff while status is "pending". Returns true on success / pending.
  Future<bool> _confirmActivation(String tranId, String successMsg) async {
    for (var attempt = 0; attempt < 5; attempt++) {
      final result = await checkoutRepo.verifyPayment(tranId);
      if (!mounted) return false;

      final verify = result.fold((_) => null, (v) => v);
      if (verify != null) {
        if (verify.status == VerifyStatus.success &&
            verify.subscriptionActivated) {
          ref.read(subscriptionProvider.notifier).refresh();
          checkoutSnack(successMsg, success: true);
          return true;
        }
        if (verify.status == VerifyStatus.failed) {
          checkoutSnack(verify.message ?? 'Payment failed.');
          return false;
        }
      }
      // pending — backoff 1,2,4,8s between checks; no wait after the last one.
      if (attempt < 4) {
        await Future.delayed(Duration(seconds: 1 << attempt));
        if (!mounted) return false;
      }
    }
    // Still pending after retries — IPN will finalize shortly.
    ref.read(subscriptionProvider.notifier).refresh();
    checkoutSnack('Payment received — we\'ll update your plan shortly.',
        success: true);
    return true;
  }

  void checkoutSnack(String msg, {bool success = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: success ? AppColors.primary : null,
      ),
    );
  }
}
