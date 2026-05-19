import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/dashboard/model/dashboard_model.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';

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
}
