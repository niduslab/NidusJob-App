import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/features/subscription/model/subscription_model.dart';
import 'package:nidusjob_mobile/src/features/subscription/provider/subscription_provider.dart';
import 'package:nidusjob_mobile/src/features/subscription/repository/subscription_repository.dart';
import 'package:nidusjob_mobile/src/features/subscription/service/payment_gateway_service.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/network/types.dart';

/// Shared checkout engine, same flow as the web (Checkout.tsx): initiate →
/// zero-cost branch → open the SSLCOMMERZ hosted page (`gateway_url`) →
/// server-side `verify` (backoff poll) → refresh subscription.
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

      if (session.gatewayUrl.isEmpty) {
        // Same message as the web when gateway_url is missing.
        checkoutSnack('Payment gateway URL not received. Please try again.');
        return false;
      }

      final outcome = await PaymentGatewayService.open(session.gatewayUrl);
      if (!mounted) return false;

      switch (outcome) {
        case GatewayOutcome.success:
          return await _confirmActivation(session.tranId, successMsg);
        case GatewayOutcome.closed:
          // Paid or just closed? Only the backend knows; check briefly.
          return await _confirmActivation(session.tranId, successMsg,
              userClosed: true);
        case GatewayOutcome.cancelled:
          return false; // user backed out — no error snackbar
        case GatewayOutcome.failed:
          checkoutSnack('Payment failed. Please try again.');
          return false;
        case GatewayOutcome.error:
          checkoutSnack('Could not open the payment page. Please try again.');
          return false;
      }
    } finally {
      if (mounted) setState(() => _checkoutBusy = false);
    }
  }

  /// Confirms activation via `verify` — the payment page's result is NOT
  /// trusted alone (the IPN activates server-side and may not have landed
  /// yet). Polls with backoff while status is "pending".
  ///
  /// [userClosed]: the user closed the page, so they may not have paid at
  /// all. Check for a shorter time, and if still pending, don't claim the
  /// payment went through. Returns true only when confirmed.
  Future<bool> _confirmActivation(String tranId, String successMsg,
      {bool userClosed = false}) async {
    final attempts = userClosed ? 4 : 5;
    for (var attempt = 0; attempt < attempts; attempt++) {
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
      if (attempt < attempts - 1) {
        await Future.delayed(Duration(seconds: 1 << attempt));
        if (!mounted) return false;
      }
    }
    // Still pending after retries — IPN will finalize shortly if they paid.
    ref.read(subscriptionProvider.notifier).refresh();
    if (userClosed) {
      if (mounted) {
        context.showInfoSnackBar(
            'We couldn\'t confirm a payment yet. If you paid, your plan will '
            'update shortly.');
      }
      return false;
    }
    checkoutSnack('Payment received — we\'ll update your plan shortly.',
        success: true);
    return true;
  }

  void checkoutSnack(String msg, {bool success = false}) {
    if (!mounted) return;
    success ? context.showSuccessSnackBar(msg) : context.showErrorSnackBar(msg);
  }
}
