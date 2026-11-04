import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/search/repository/endpoints.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/utils/api_error.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';

class SearchPage {
  final List<JobModel> jobs;
  final int totalResults;
  final bool hasMore;
  final int page;

  const SearchPage({
    required this.jobs,
    required this.totalResults,
    required this.hasMore,
    required this.page,
  });
}

class SearchRepository {
  final Dio _dio;
  const SearchRepository({required Dio dio}) : _dio = dio;

  FutureEither<SearchPage> searchJobs({
    required String query,
    String locationQuery = '',
    String jobType = '',
    String experienceLevel = '',
    String education = '',
    String jobCategory = '',
    String payRange = '',
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final params = <String, dynamic>{
        'search_query': query,
        'page': page,
        'limit': limit,
      };
      if (locationQuery.isNotEmpty) params['location_query'] = locationQuery;
      if (jobType.isNotEmpty) params['job_type'] = jobType;
      if (experienceLevel.isNotEmpty) params['experience_level'] = experienceLevel;
      if (education.isNotEmpty) params['education'] = education;
      if (jobCategory.isNotEmpty) params['job_category'] = jobCategory;
      if (payRange.isNotEmpty) params['pay_range'] = payRange;

      final res = await _dio.post(
        SearchEndpoints.searchJobs,
        queryParameters: params,
      );

      final data = res.data as Map<String, dynamic>;
      final rawResults = (data['results'] as List<dynamic>?) ?? [];
      final pagination = data['pagination'] as Map<String, dynamic>? ?? {};

      final jobs = rawResults
          .map((j) => JobModel.fromSearch(j as Map<String, dynamic>))
          .toList();

      return right(SearchPage(
        jobs: jobs,
        totalResults: (pagination['total_results'] as num?)?.toInt() ?? jobs.length,
        hasMore: pagination['has_next'] as bool? ?? false,
        page: page,
      ));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // GET /ai/search/history/
  FutureEither<List<String>> getSearchHistory() async {
    try {
      final res = await _dio.get(SearchEndpoints.searchHistory);
      final data = res.data;
      List<dynamic> raw;
      if (data is List) {
        raw = data;
      } else if (data is Map<String, dynamic>) {
        raw = (data['data'] as List<dynamic>?) ?? (data['results'] as List<dynamic>?) ?? [];
      } else {
        raw = [];
      }
      final queries = raw.map((e) {
        if (e is String) return e;
        if (e is Map<String, dynamic>) {
          return (e['query'] ?? e['search_query'] ?? '').toString();
        }
        return e.toString();
      }).where((s) => s.isNotEmpty).toList();
      return right(queries);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // GET /ai/search/popular-queries/
  FutureEither<List<String>> getPopularQueries() async {
    try {
      final res = await _dio.get(SearchEndpoints.popularQueries);
      final data = res.data;
      List<dynamic> raw;
      if (data is List) {
        raw = data;
      } else if (data is Map<String, dynamic>) {
        raw = (data['data'] as List<dynamic>?) ?? (data['results'] as List<dynamic>?) ?? [];
      } else {
        raw = [];
      }
      final queries = raw.map((e) {
        if (e is String) return e;
        if (e is Map<String, dynamic>) {
          return (e['query'] ?? e['search_query'] ?? '').toString();
        }
        return e.toString();
      }).where((s) => s.isNotEmpty).toList();
      return right(queries);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }
}
