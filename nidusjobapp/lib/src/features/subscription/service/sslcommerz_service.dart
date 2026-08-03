import 'package:flutter/foundation.dart';
import 'package:flutter_sslcommerz/model/SSLCSdkType.dart';
import 'package:flutter_sslcommerz/model/SSLCTransactionInfoModel.dart';
import 'package:flutter_sslcommerz/model/SSLCommerzInitialization.dart';
import 'package:flutter_sslcommerz/model/SSLCurrencyType.dart';
import 'package:flutter_sslcommerz/sslcommerz.dart';

import 'package:nidusjob_mobile/src/const/sslcommerz_config.dart';
import 'package:nidusjob_mobile/src/features/subscription/model/subscription_model.dart';

/// Outcome of the native SSLCOMMERZ payment sheet.
///
/// This is UI feedback ONLY — it does NOT mean the subscription is active.
/// Activation is confirmed server-side via `verifyPayment` (the backend IPN is
/// the source of truth). [valid] just means the sheet reported a good payment.
enum SslcPaymentOutcome { valid, failed, cancelled, error }

class SslcommerzService {
  SslcommerzService._();

  /// Launches the native SSLCOMMERZ payment sheet for a backend-created session.
  ///
  /// MUST reuse the backend's [PaymentSessionModel.tranId] — if the SDK
  /// generated its own, the backend could not match the payment and activation
  /// would never fire.
  static Future<SslcPaymentOutcome> pay(
    PaymentSessionModel session, {
    required String ipnUrl,
  }) async {
    try {
      final sslcommerz = Sslcommerz(
        initializer: SSLCommerzInitialization(
          sdkType: session.sandbox ? SSLCSdkType.TESTBOX : SSLCSdkType.LIVE,
          store_id: session.storeId,
          store_passwd: SslcommerzConfig.storePasswd,
          total_amount: session.amount,
          currency: SSLCurrencyType.BDT, // backend sends BDT; SDK supports BDT
          tran_id: session.tranId, // reuse backend tran_id — do not generate
          product_category: session.productCategory,
          ipn_url: ipnUrl,
        ),
      );

      final SSLCTransactionInfoModel result = await sslcommerz.payNow();
      final status = result.status?.toUpperCase() ?? '';
      switch (status) {
        case 'VALID':
        case 'VALIDATED':
          return SslcPaymentOutcome.valid;
        case 'CANCELLED':
        case 'CLOSED':
          return SslcPaymentOutcome.cancelled;
        default:
          return SslcPaymentOutcome.failed;
      }
    } catch (e) {
      if (kDebugMode) debugPrint('[SSLC] payNow failed: $e');
      return SslcPaymentOutcome.error;
    }
  }
}
