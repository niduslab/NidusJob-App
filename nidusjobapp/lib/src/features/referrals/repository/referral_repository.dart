import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/referrals/model/referral_model.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/utils/api_error.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';
import 'package:nidusjob_mobile/src/utils/talker.dart';

typedef Page<T> = ({List<T> items, bool hasMore});

class ReferralRepository {
  final Dio _dio;

  const ReferralRepository({required Dio dio}) : _dio = dio;

  FutureEither<ReferralDashboard> dashboard() => _call(() async {
    final r = await _dio.get('/referrals/me/dashboard/');
    return ReferralDashboard.fromJson(r.data as Map<String, dynamic>);
  });

  /// QR PNG — fetched through the authenticated client.
  FutureEither<Uint8List> qrPng() => _call(() async {
    final r = await _dio.get<List<int>>(
      '/referrals/me/qr/',
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(r.data ?? const []);
  });

  /// [status]: null = all, or pending | verified | rejected.
  FutureEither<Page<MyReferral>> referrals(int page, {String? status}) => _page(
    '/referrals/me/referrals/',
    page,
    MyReferral.fromJson,
    status: status,
  );

  FutureEither<Page<ReferralTransaction>> earnings(int page) =>
      _page('/referrals/me/earnings/', page, ReferralTransaction.fromJson);

  FutureEither<Page<CashoutRequest>> cashouts(int page) =>
      _page('/referrals/me/cashouts/', page, CashoutRequest.fromJson);

  FutureEither<void> requestCashout({
    required double amount,
    required String method,
    required String account,
  }) => _call(
    () => _dio.post(
      '/referrals/me/cashouts/',
      data: {
        'amount': amount.toStringAsFixed(2),
        'method': method,
        'account_number': account,
      },
    ),
  );

  FutureEither<void> cancelCashout(int id) =>
      _call(() => _dio.post('/referrals/me/cashouts/$id/cancel/'));

  /// Logs one "share our Facebook page" button tap (web FacebookShareCard).
  FutureEither<void> logFacebookShare(String channel) => _call(
    () =>
        _dio.post('/referrals/me/facebook-share/', data: {'channel': channel}),
  );

  FutureEither<Page<T>> _page<T>(
    String path,
    int page,
    T Function(Map<String, dynamic>) parse, {
    String? status,
  }) => _call(() async {
    final r = await _dio.get(
      path,
      queryParameters: {'page': page, 'page_size': 20, 'status': ?status},
    );
    final body = r.data as Map<String, dynamic>;
    final raw = (body['data'] ?? body['results']) as List<dynamic>? ?? const [];
    final p = body['pagination'] as Map<String, dynamic>?;
    final totalPages = (p?['total_pages'] as num?)?.toInt() ?? 1;
    return (
      items: raw.cast<Map<String, dynamic>>().map(parse).toList(),
      hasMore: page < totalPages,
    );
  });

  Future<Either<Failure, T>> _call<T>(Future<T> Function() run) async {
    try {
      return right(await run());
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      talker.handle(e, st, 'Referral response parse failed');
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }
}
