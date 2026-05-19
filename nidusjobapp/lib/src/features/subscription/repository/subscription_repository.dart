import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/subscription/model/subscription_model.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/utils/api_error.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';

import 'endpoints.dart';

class SubscriptionRepository {
  final Dio _dio;
  const SubscriptionRepository({required Dio dio}) : _dio = dio;

  // GET /payment/subscription/current/
  // Response: { success, subscription: ActiveSubscription|null, credits: UserCredits }
  FutureEither<CurrentSubscriptionModel> getCurrentSubscription() async {
    try {
      final resp = await _dio.get(SubscriptionEndpoints.currentSubscription);
      return right(
          CurrentSubscriptionModel.fromJson(resp.data as Map<String, dynamic>));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // GET /payment/history/ + GET /payment/subscription/history/ (parallel)
  // Payment response: { success, count, payments: PaymentRecord[] }
  // History response: { success, transactions: { count, data: SubscriptionTransaction[] } }
  FutureEither<BillingHistoryModel> getBillingHistory() async {
    try {
      final results = await Future.wait([
        _dio.get(SubscriptionEndpoints.paymentHistory),
        _dio.get(SubscriptionEndpoints.subscriptionHistory),
      ]);

      final paymentData = results[0].data as Map<String, dynamic>;
      final historyData = results[1].data as Map<String, dynamic>;

      final payments =
          ((paymentData['payments'] as List<dynamic>?) ?? [])
              .cast<Map<String, dynamic>>()
              .map(PaymentRecordModel.fromJson)
              .toList();

      final txRaw = historyData['transactions'] as Map<String, dynamic>? ?? {};
      final transactions =
          ((txRaw['data'] as List<dynamic>?) ?? [])
              .cast<Map<String, dynamic>>()
              .map(SubscriptionTransactionModel.fromJson)
              .toList();

      return right(
          BillingHistoryModel(payments: payments, transactions: transactions));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }
}
