import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';

import 'endpoints.dart';

class JobRepository {
  final Dio _dio;

  const JobRepository({required Dio dio}) : _dio = dio;

  // GET /jobs/posts/{slug}/
  FutureEither<JobModel> getJobDetail(String slug) async {
    try {
      final resp = await _dio.get(JobEndpoints.jobDetail(slug));
      final mediaBase =
          _dio.options.baseUrl.replaceAll(RegExp(r'/api/v\d+/?$'), '');
      final data = resp.data['data'] as Map<String, dynamic>;
      return right(JobModel.fromDetail(data, mediaBaseUrl: mediaBase));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // POST /auth/profile/saved-jobs/toggle/
  // Returns the new is_saved state for the job.
  FutureEither<bool> toggleSaveJob(String jobId) async {
    try {
      final resp = await _dio.post(
        JobEndpoints.toggleSave,
        data: {'job_id': jobId},
      );
      final isSaved = resp.data['is_saved'] as bool? ?? false;
      return right(isSaved);
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // POST /ai/jobs/recommend-for-profile/
  // No body required — the backend reads the authenticated user from the cookie.
  FutureEither<List<JobModel>> getRecommendedJobs() async {
    try {
      final resp = await _dio.post(JobEndpoints.recommendForProfile);
      final mediaBase =
          _dio.options.baseUrl.replaceAll(RegExp(r'/api/v\d+/?$'), '');
      final recs =
          resp.data['data']['recommendations'] as List<dynamic>;
      final jobs = recs
          .map((j) => JobModel.fromRecommendation(
                j as Map<String, dynamic>,
                mediaBaseUrl: mediaBase,
              ))
          .toList();
      return right(jobs);
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }
}
