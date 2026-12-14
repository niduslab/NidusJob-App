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

  // ── Result filtering, ported from the web ─────────────────────────────────
  // The AI search does not treat the filters as strict (logged-in results can
  // include other job types, e.g. external jobs). The web therefore filters
  // each page of results itself: nidus-job-frontend
  // src/pages/Job/JobSearchResult/JobSearchResult.tsx (normalizeFilterValue,
  // parseNumericRange, matchesExperienceFilter, filteredResults). The code
  // below follows it rule by rule, including JavaScript's number coercion,
  // so the app and the web show the same jobs for the same filters.

  /// web: normalizeFilterValue — "Part Time" / "part_time" → "part-time".
  static String _normalize(Object? value) {
    final s = _jsTruthy(value) ? value.toString() : '';
    return s.trim().toLowerCase().replaceAll(RegExp(r'[_\s&-]+'), '-');
  }

  /// JavaScript truthiness for JSON values (for `a || b`).
  static bool _jsTruthy(Object? v) =>
      v != null && v != false && v != '' && v != 0;

  /// JavaScript `Number(v)` for JSON values: null → 0, "" → 0,
  /// unparseable → NaN.
  static double _jsNumber(Object? v) {
    if (v == null) return 0;
    if (v is num) return v.toDouble();
    if (v is bool) return v ? 1 : 0;
    final s = v.toString().trim();
    if (s.isEmpty) return 0;
    return double.tryParse(s) ?? double.nan;
  }

  /// A job field compared directly with a number in JS: a missing key is
  /// `undefined`, which becomes NaN (so every comparison is false).
  static double _jsField(Map<String, dynamic> job, String key) =>
      job.containsKey(key) ? _jsNumber(job[key]) : double.nan;

  /// web: parseNumericRange — "10000_30000" → (10000, 30000).
  static (double, double)? _parseNumericRange(String value) {
    if (value.isEmpty) return null;
    final parts = value.split('_');
    final min = _jsNumber(parts[0]);
    final max = parts.length > 1 ? _jsNumber(parts[1]) : double.nan;
    if (!min.isFinite || !max.isFinite) return null;
    return (min, max);
  }

  /// web: matchesExperienceFilter.
  static bool _matchesExperience(
      Map<String, dynamic> job, String experienceLevel) {
    if (experienceLevel.isEmpty) return true;
    if (_normalize(job['experience_level']) == _normalize(experienceLevel)) {
      return true;
    }
    final m = RegExp(r'^(\d+)_(\d+)_years$').firstMatch(experienceLevel);
    if (m == null) return false;
    final minYears = double.parse(m.group(1)!);
    final maxYears = double.parse(m.group(2)!);
    return _jsField(job, 'experience_min') >= minYears &&
        _jsField(job, 'experience_max') <= maxYears;
  }

  /// web: the `filteredResults` predicate.
  static bool _matchesFilters(
    Map<String, dynamic> job, {
    required String jobType,
    required String experienceLevel,
    required String education,
    required String payRange,
    required String jobCategory,
  }) {
    final selectedJobType = _normalize(jobType);
    final type = _normalize(
        _jsTruthy(job['contract_type']) ? job['contract_type'] : job['job_type']);
    if (selectedJobType.isNotEmpty && type != selectedJobType) return false;

    if (!_matchesExperience(job, experienceLevel)) return false;

    final selectedEducation = _normalize(education);
    if (selectedEducation.isNotEmpty &&
        selectedEducation != _normalize(job['education_level'])) {
      return false;
    }

    final range = _parseNumericRange(payRange);
    if (range != null) {
      final (selectedMin, selectedMax) = range;
      final jobMinSalary = _jsNumber(job['salary_min'] ?? 0);
      final jobMaxSalary = _jsNumber(job['salary_max'] ?? 0);
      // Keep jobs whose salary band overlaps the selected pay range.
      if (jobMaxSalary < selectedMin || jobMinSalary > selectedMax) {
        return false;
      }
    }

    final selectedCategory = _normalize(jobCategory);
    final category = _normalize(_jsTruthy(job['category_name'])
        ? job['category_name']
        : job['category']);
    if (selectedCategory.isNotEmpty && selectedCategory != category) {
      return false;
    }

    return true;
  }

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

      // Same client-side filtering as the web (see _matchesFilters).
      final jobs = rawResults
          .cast<Map<String, dynamic>>()
          .where((j) => _matchesFilters(
                j,
                jobType: jobType,
                experienceLevel: experienceLevel,
                education: education,
                payRange: payRange,
                jobCategory: jobCategory,
              ))
          .map(JobModel.fromSearch)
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
