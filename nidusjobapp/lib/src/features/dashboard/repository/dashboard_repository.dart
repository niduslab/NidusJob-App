import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/dashboard/model/dashboard_insights_model.dart';
import 'package:nidusjob_mobile/src/features/dashboard/model/dashboard_model.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/utils/api_error.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';
import 'package:nidusjob_mobile/src/utils/talker.dart';

import 'endpoints.dart';

class DashboardRepository {
  final Dio _dio;

  const DashboardRepository({required Dio dio}) : _dio = dio;

  FutureEither<DashboardModel> getDashboard() async {
    try {
      final resp = await _dio.get(DashboardEndpoints.jobseeker);
      return right(
          DashboardModel.fromJson(resp.data as Map<String, dynamic>));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // GET /dashboard/jobseeker/insights/
  FutureEither<DashboardInsightsModel> getInsights() async {
    try {
      final resp = await _dio.get(DashboardEndpoints.insights);
      final body = resp.data as Map<String, dynamic>;
      final data = body['data'] is Map<String, dynamic>
          ? body['data'] as Map<String, dynamic>
          : body;
      return right(DashboardInsightsModel.fromJson(data));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      talker.handle(e, st, 'Parsing ${DashboardEndpoints.insights} failed');
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }
}
