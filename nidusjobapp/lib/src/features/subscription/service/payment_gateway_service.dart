import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';

/// How the hosted payment page ended.
///
/// UI feedback ONLY: it never means the plan is active. Activation is always
/// confirmed with the backend (`verifyPayment`); the SSLCOMMERZ IPN to the
/// backend is the source of truth.
enum GatewayOutcome {
  /// The page redirected back to the app with status=success.
  success,

  /// The page redirected back to the app with status=failed.
  failed,

  /// The page redirected back to the app with status=cancelled.
  cancelled,

  /// The user closed the window. Paid or not is unknown: ask the backend.
  closed,

  /// The window could not be opened.
  error,
}

/// Opens the SSLCOMMERZ hosted payment page, the same `gateway_url` the web
/// checkout sends the browser to (nidus-job-frontend Checkout.tsx:
/// `window.location.href = response.gateway_url`). The store password stays
/// on the backend; the app holds no payment secrets.
///
/// Uses the secure in-app browser (ASWebAuthenticationSession on iOS, Custom
/// Tab on Android) because it reports when the user closes it. If the backend
/// later redirects mobile payments to `nidusjob://payment-callback?status=…`,
/// the window closes by itself and the status is read here.
class PaymentGatewayService {
  PaymentGatewayService._();

  static const _callbackScheme = 'nidusjob';

  static Future<GatewayOutcome> open(String gatewayUrl) async {
    try {
      final callback = await FlutterWebAuth2.authenticate(
        url: gatewayUrl,
        callbackUrlScheme: _callbackScheme,
        // No shared browser cookies needed, and on iOS this skips the
        // "wants to use … to sign in" prompt, which reads wrong for payment.
        options: const FlutterWebAuth2Options(preferEphemeral: true),
      );
      final status =
          Uri.parse(callback).queryParameters['status']?.toLowerCase() ?? '';
      return switch (status) {
        'success' || 'valid' || 'validated' => GatewayOutcome.success,
        'failed' || 'fail' => GatewayOutcome.failed,
        'cancelled' || 'cancel' || 'canceled' => GatewayOutcome.cancelled,
        _ => GatewayOutcome.closed,
      };
    } on PlatformException catch (e) {
      // Raised when the user closes the window (both platforms).
      if (e.code == 'CANCELED') return GatewayOutcome.closed;
      if (kDebugMode) debugPrint('[Payment] gateway failed: ${e.code} ${e.message}');
      return GatewayOutcome.error;
    } catch (e) {
      if (kDebugMode) debugPrint('[Payment] gateway failed: $e');
      return GatewayOutcome.error;
    }
  }
}
