import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/external_jobs/model/external_job_model.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/utils/api_error.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';

import 'endpoints.dart';

class ExternalJobsRepository {
  final Dio _dio;

  const ExternalJobsRepository({required Dio dio}) : _dio = dio;

  // GET /auth/profile/external-saved-jobs/?page=&search=
  Future<Either<Failure, ({List<ExternalJobModel> jobs, bool hasMore})>>
      getExternalJobs({String? search, int page = 1}) async {
    try {
      final params = <String, dynamic>{'page': page};
      if (search != null && search.isNotEmpty) params['search'] = search;
      final resp = await _dio.get(
        ExternalJobsEndpoints.externalSavedJobs,
        queryParameters: params,
      );
      final body = resp.data;
      List<dynamic> rawJobs;
      bool hasMore = false;
      if (body is Map<String, dynamic>) {
        rawJobs = (body['data'] as List<dynamic>?) ?? const [];
        final pagination = body['pagination'] as Map<String, dynamic>?;
        hasMore = pagination?['next'] != null;
      } else if (body is List) {
        rawJobs = body;
      } else {
        rawJobs = const [];
      }
      final jobs = rawJobs
          .cast<Map<String, dynamic>>()
          .map(ExternalJobModel.fromJson)
          .toList();
      return right((jobs: jobs, hasMore: hasMore));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // POST /auth/profile/external-saved-jobs/
  FutureEither<ExternalJobModel> createExternalJob({
    required String jobTitle,
    required String originalJobUrl,
    required String companyName,
    String? jobDescription,
  }) async {
    try {
      final resp = await _dio.post(
        ExternalJobsEndpoints.externalSavedJobs,
        data: {
          'job_title': jobTitle,
          'original_job_url': originalJobUrl,
          'company_name': companyName,
          if (jobDescription != null && jobDescription.isNotEmpty)
            'job_description': jobDescription,
        },
      );
      final body = resp.data;
      final jobData = body is Map<String, dynamic>
          ? ((body['data'] as Map<String, dynamic>?) ?? body)
          : body as Map<String, dynamic>;
      return right(ExternalJobModel.fromJson(jobData));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // DELETE /auth/profile/external-saved-jobs/{id}/
  FutureEither<void> deleteExternalJob(String id) async {
    try {
      await _dio.delete(ExternalJobsEndpoints.deleteExternalJob(id));
      return right(null);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }
}
