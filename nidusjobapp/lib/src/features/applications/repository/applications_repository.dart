import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/applications/model/application_model.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/utils/api_error.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';

import 'endpoints.dart';

class ApplicationsPage {
  final List<ApplicationModel> applications;
  final Map<String, int> counts; // total + per-status counts
  final bool hasMore;

  const ApplicationsPage({
    required this.applications,
    required this.counts,
    required this.hasMore,
  });

  static const _emptyCounts = <String, int>{
    'all': 0,
    'submitted': 0,
    'under_review': 0,
    'shortlisted': 0,
    'accepted': 0,
    'rejected': 0,
    'withdrawn': 0,
  };

  static const empty =
      ApplicationsPage(applications: [], counts: _emptyCounts, hasMore: false);
}

class ApplicationsRepository {
  final Dio _dio;

  const ApplicationsRepository({required Dio dio}) : _dio = dio;

  // GET /jobs/applications/my-applications/?page=&search=&status=
  Future<Either<Failure, ApplicationsPage>> getMyApplications({
    String? search,
    String? status,
    int page = 1,
  }) async {
    try {
      final params = <String, dynamic>{'page': page};
      if (search != null && search.isNotEmpty) params['search'] = search;
      if (status != null && status.isNotEmpty) params['status'] = status;
      final resp = await _dio.get(
        ApplicationsEndpoints.myApplications,
        queryParameters: params,
      );
      final data = (resp.data['data'] as List<dynamic>?) ?? const [];
      final applications = data
          .cast<Map<String, dynamic>>()
          .map(ApplicationModel.fromJson)
          .toList();
      final metaJson = resp.data['meta'] as Map<String, dynamic>? ?? const {};
      final counts = <String, int>{
        'all': metaJson['total_applications'] as int? ?? 0,
        'submitted': metaJson['submitted'] as int? ?? 0,
        'under_review': metaJson['under_review'] as int? ?? 0,
        'shortlisted': (metaJson['shortlisted'] as int? ?? 0) +
            (metaJson['silver_candidate'] as int? ?? 0),
        'accepted': metaJson['accepted'] as int? ?? 0,
        'rejected': metaJson['rejected'] as int? ?? 0,
        'withdrawn': metaJson['withdrawn'] as int? ?? 0,
      };
      final pagination =
          resp.data['pagination'] as Map<String, dynamic>? ?? const {};
      final hasMore = pagination['next'] != null;
      return right(ApplicationsPage(
        applications: applications,
        counts: counts,
        hasMore: hasMore,
      ));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }
}
