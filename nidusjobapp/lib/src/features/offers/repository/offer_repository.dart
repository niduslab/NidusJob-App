import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/offers/model/offer_model.dart';
import 'package:nidusjob_mobile/src/features/subscription/model/subscription_model.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/utils/api_error.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';
import 'package:nidusjob_mobile/src/utils/talker.dart';

class OfferRepository {
  final Dio _dio;

  const OfferRepository({required Dio dio}) : _dio = dio;

  /// Live job-seeker offers, highest priority first. [placement] is optional:
  /// the app has one offer surface (the banner), so by default it shows an
  /// offer whatever web placement the admin picked (top bar / modal /
  /// pricing card) — otherwise a modal-only offer would never appear.
  FutureEither<List<OfferModel>> getActive({String? placement}) =>
      _call(() async {
        final resp = await _dio.get(
          '/payment/offers/active/',
          queryParameters: {'placement': ?placement, 'audience': 'job_seeker'},
        );
        return (resp.data['offers'] as List<dynamic>? ?? const [])
            .cast<Map<String, dynamic>>()
            .map(OfferModel.fromJson)
            .toList();
      });

  /// Single offer with plan perks (`highlights`) — the offer page.
  FutureEither<OfferModel> getOffer(String slug) => _call(() async {
        final resp = await _dio.get('/payment/offers/$slug/');
        return OfferModel.fromJson(resp.data['offer'] as Map<String, dynamic>);
      });

  /// Claims for the logged-in user: returns the plan and the coupon pricing,
  /// ready for checkout (same shape as /payment/coupon/apply/ + plan).
  FutureEither<({SubscriptionPlan plan, CouponResult coupon})> claim(
          String slug) =>
      _call(() async {
        final resp = await _dio.post('/payment/offers/$slug/claim/');
        final body = resp.data as Map<String, dynamic>;
        return (
          plan: SubscriptionPlan.fromJson(body['plan'] as Map<String, dynamic>),
          coupon: CouponResult.fromJson(body),
        );
      });

  Future<Either<Failure, T>> _call<T>(Future<T> Function() run) async {
    try {
      return right(await run());
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      talker.handle(e, st, 'Offer response parse failed');
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }
}
