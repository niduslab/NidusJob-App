import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/app_version/model/app_version_model.dart';
import 'package:nidusjob_mobile/src/features/app_version/repository/endpoints.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/utils/api_error.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';

class AppVersionRepository {
  final Dio _dio;

  const AppVersionRepository({required Dio dio}) : _dio = dio;

  /// Public endpoint, no auth. Capped at 8s so a slow/unreachable server
  /// never stalls the splash screen — callers must fail open on the left.
  FutureEither<AppVersionModel> check({
    required String platform,
    required String version,
  }) async {
    try {
      final res = await _dio
          .get(
            AppVersionEndpoints.check,
            queryParameters: {'platform': platform, 'version': version},
          )
          .timeout(const Duration(seconds: 8));
      final data = res.data['data'] as Map<String, dynamic>;
      return right(AppVersionModel.fromJson(data));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }
}
