import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';

import 'endpoints.dart';

class SavedJobsRepository {
  final Dio _dio;

  const SavedJobsRepository({required Dio dio}) : _dio = dio;

  FutureEither<List<JobModel>> getSavedJobs() async {
    try {
      final resp = await _dio.get(SavedJobsEndpoints.savedJobs);
      final data = resp.data['data'] as List<dynamic>;
      final jobs = data
          .map((j) => JobModel.fromSavedJob(j as Map<String, dynamic>))
          .toList();
      return right(jobs);
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // Returns updated is_saved value for the toggled job.
  FutureEither<bool> toggleSave(String jobId) async {
    try {
      final resp = await _dio.post(
        SavedJobsEndpoints.toggleSave,
        data: {'job_id': jobId},
      );
      final isSaved = resp.data['is_saved'] as bool? ?? false;
      return right(isSaved);
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }
}
