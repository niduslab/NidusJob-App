import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/external_jobs/model/external_job_model.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';

import 'endpoints.dart';

class ExternalJobsRepository {
  final Dio _dio;

  const ExternalJobsRepository({required Dio dio}) : _dio = dio;

  FutureEither<List<ExternalJobModel>> getExternalJobs() async {
    try {
      final resp =
          await _dio.get(ExternalJobsEndpoints.externalSavedJobs);
      // Response is a flat array
      final raw = resp.data;
      final list = raw is List
          ? raw
          : (raw['data'] as List<dynamic>? ?? []);
      final jobs = list
          .map((j) =>
              ExternalJobModel.fromJson(j as Map<String, dynamic>))
          .toList();
      return right(jobs);
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }
}
