import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/utils/api_error.dart';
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

  // GET /jobs/posts/?search=&page=
  Future<Either<Failure, ({List<JobModel> jobs, bool hasMore})>> getAllJobs({
    String? search,
    int page = 1,
  }) async {
    try {
      final params = <String, dynamic>{'page': page};
      if (search != null && search.isNotEmpty) params['search'] = search;
      final resp = await _dio.get(JobEndpoints.allJobs, queryParameters: params);

      final body = resp.data;
      final List<dynamic> results;
      bool hasMore = false;

      if (body is Map<String, dynamic>) {
        results = (body['results'] ?? body['data'] ?? []) as List<dynamic>;
        hasMore = body['next'] != null;
      } else if (body is List) {
        results = body;
      } else {
        results = [];
      }

      final jobs = results
          .cast<Map<String, dynamic>>()
          .map((j) => JobModel.fromSavedJob({...j, 'is_saved': j['is_saved'] ?? false}))
          .toList();

      return right((jobs: jobs, hasMore: hasMore));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // POST /ai/jobs/recommend-for-profile/?search=&page=
  // No body required — the backend reads the authenticated user from the cookie.
  // Supports search + page query params; response wraps a DRF pagination
  // envelope (next/count) with the recommendations under `data.recommendations`.
  Future<Either<Failure, ({List<JobModel> jobs, bool hasMore})>>
      getRecommendedJobs({String? search, int page = 1}) async {
    try {
      final params = <String, dynamic>{'page': page};
      if (search != null && search.isNotEmpty) params['search'] = search;
      final resp = await _dio.post(
        JobEndpoints.recommendForProfile,
        queryParameters: params,
      );
      final mediaBase =
          _dio.options.baseUrl.replaceAll(RegExp(r'/api/v\d+/?$'), '');

      final body = resp.data as Map<String, dynamic>;
      final hasMore = body['next'] != null;
      final data = body['data'] as Map<String, dynamic>? ?? {};
      final recs = (data['recommendations'] as List<dynamic>?) ?? const [];
      final jobs = recs
          .map((j) => JobModel.fromRecommendation(
                j as Map<String, dynamic>,
                mediaBaseUrl: mediaBase,
              ))
          .toList();
      return right((jobs: jobs, hasMore: hasMore));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // POST /jobs/applications/apply/  (multipart/form-data)
  // Returns the new application ID on success.
  Future<Either<Failure, int>> applyForJob({
    required String jobId,
    int? resumeId,
    String? coverLetter,
  }) async {
    try {
      final fields = <String, dynamic>{'job': jobId};
      if (resumeId != null) fields['resume_id'] = resumeId;
      if (coverLetter != null && coverLetter.isNotEmpty) {
        fields['cover_letter'] = coverLetter;
      }
      final resp = await _dio.post(
        JobEndpoints.apply,
        data: FormData.fromMap(fields),
      );
      final body = resp.data as Map<String, dynamic>;
      final nested = body['data'];
      final appId = body['application_id'] ??
          (nested is Map ? nested['id'] ?? nested['application_id'] : null) ??
          0;
      return right(appId as int);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }
}
