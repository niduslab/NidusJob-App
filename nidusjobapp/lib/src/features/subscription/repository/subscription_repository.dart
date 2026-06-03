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

  // GET /payment/subscription/plans/?user_type=job_seeker
  FutureEither<List<SubscriptionPlan>> getPlans() async {
    try {
      final resp = await _dio.get(
        SubscriptionEndpoints.plans,
        queryParameters: {'user_type': 'job_seeker'},
      );
      List<dynamic> rawList = [];
      if (resp.data is List) {
        rawList = resp.data as List<dynamic>;
      } else if (resp.data is Map) {
        final data = resp.data as Map<String, dynamic>;
        rawList = (data['plans'] as List<dynamic>?) ?? (data['data'] as List<dynamic>?) ?? [];
      }
      
      final plans = rawList
          .cast<Map<String, dynamic>>()
          .map(SubscriptionPlan.fromJson)
          .toList();
      return right(plans);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // GET /payment/subscription/credit-packages/?user_type=job_seeker
  FutureEither<List<CreditPackage>> getCreditPackages() async {
    try {
      final resp = await _dio.get(
        SubscriptionEndpoints.creditPackages,
        queryParameters: {'user_type': 'job_seeker'},
      );
      List<dynamic> rawList = [];
      if (resp.data is List) {
        rawList = resp.data as List<dynamic>;
      } else if (resp.data is Map) {
        final data = resp.data as Map<String, dynamic>;
        rawList = (data['packages'] as List<dynamic>?) ?? (data['data'] as List<dynamic>?) ?? [];
      }

      final packages = rawList
          .cast<Map<String, dynamic>>()
          .map(CreditPackage.fromJson)
          .toList();
      return right(packages);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // POST /payment/subscription/initiate/ → { gateway_url, transaction_id }
  FutureEither<String> initiatePayment(int planId) async {
    try {
      final resp = await _dio.post(
        SubscriptionEndpoints.initiatePayment,
        data: {'plan_id': planId},
      );
      final gatewayUrl =
          (resp.data as Map<String, dynamic>)['gateway_url'] as String? ?? '';
      return right(gatewayUrl);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // POST /payment/subscription/credits/purchase/ → { success }
  FutureEither<void> purchaseCredits(int packageId) async {
    try {
      await _dio.post(
        SubscriptionEndpoints.purchaseCredits,
        data: {'package_id': packageId},
      );
      return right(null);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // POST /payment/coupon/apply/
  FutureEither<CouponResult> applyCoupon(String couponCode, int planId) async {
    try {
      final resp = await _dio.post(
        SubscriptionEndpoints.applyCoupon,
        data: {'coupon_code': couponCode, 'plan_id': planId},
      );
      return right(
          CouponResult.fromJson(resp.data as Map<String, dynamic>));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // POST /payment/subscription/cancel/
  FutureEither<void> cancelSubscription() async {
    try {
      await _dio.post(SubscriptionEndpoints.cancelSubscription);
      return right(null);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // GET /payment/subscription/per-job-plans/
  FutureEither<List<PerJobPlan>> getPerJobPlans() async {
    try {
      final resp = await _dio.get(SubscriptionEndpoints.perJobPlans);
      List<dynamic> rawList = [];
      if (resp.data is List) {
        rawList = resp.data as List<dynamic>;
      } else if (resp.data is Map) {
        final data = resp.data as Map<String, dynamic>;
        rawList = (data['plans'] as List<dynamic>?) ?? (data['data'] as List<dynamic>?) ?? [];
      }
      return right(rawList
          .cast<Map<String, dynamic>>()
          .map(PerJobPlan.fromJson)
          .toList());
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // POST /payment/subscription/per-job/purchase/
  FutureEither<String> purchasePerJobPlan(int planId) async {
    try {
      final resp = await _dio.post(
        SubscriptionEndpoints.perJobPurchase,
        data: {'plan_id': planId},
      );
      final gatewayUrl =
          (resp.data as Map<String, dynamic>)['gateway_url'] as String? ?? '';
      return right(gatewayUrl);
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
