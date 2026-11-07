import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/applications/model/application_detail_model.dart';
import 'package:nidusjob_mobile/src/features/applications/model/application_model.dart';
import 'package:nidusjob_mobile/src/features/applications/model/application_tracker_model.dart';
import 'package:nidusjob_mobile/src/features/applications/model/interview_question_model.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/utils/api_error.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';
import 'package:nidusjob_mobile/src/utils/talker.dart';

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
    'interview_scheduled': 0,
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
        'interview_scheduled': metaJson['interview_scheduled'] as int? ?? 0,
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

  // POST /ai/interview-questions/generate/
  FutureEither<SmartGuideResult> generateInterviewQuestions(int jobId) async {
    try {
      final resp = await _dio.post(
        ApplicationsEndpoints.generateInterviewQuestions,
        data: {'job_id': jobId},
      );
      final data = resp.data['data'] as Map<String, dynamic>? ?? {};
      final rawList = data['questions'] as List<dynamic>? ?? [];
      final questions = rawList
          .cast<Map<String, dynamic>>()
          .map(InterviewQuestion.fromJson)
          .toList();
      final source = resp.data['response_source'] as String?;
      return right(SmartGuideResult(
        questions: questions,
        fromCache: source == 'cache',
      ));
    } on DioException catch (e, st) {
      if (e.response?.statusCode == 403) {
        return left(const Failure(
          message:
              'You have no interview prep credits remaining. Upgrade your plan to continue.',
          code: 'INSUFFICIENT_CREDITS',
        ));
      }
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // POST /jobs/applications/{id}/boost/
  FutureEither<String> boostApplication(String applicationId) async {
    try {
      final resp = await _dio.post(
        ApplicationsEndpoints.boostApplication(applicationId),
      );
      final message = resp.data['message'] as String? ??
          'Your application has been boosted successfully.';
      return right(message);
    } on DioException catch (e, st) {
      if (e.response?.statusCode == 403) {
        return left(const Failure(
          message:
              'No boost credits remaining. Upgrade your plan to boost applications.',
          code: 'INSUFFICIENT_CREDITS',
        ));
      }
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // GET /jobs/interviews/{id}/
  Future<Either<Failure, Map<String, dynamic>>> getInterviewDetail(
      String interviewId) async {
    try {
      final resp = await _dio.get(
        ApplicationsEndpoints.interviewDetail(interviewId),
      );
      final data = resp.data['data'] as Map<String, dynamic>? ?? resp.data as Map<String, dynamic>;
      return right(data);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // DELETE /jobs/applications/{id}/
  FutureEither<String> withdrawApplication(String applicationId) async {
    try {
      final resp = await _dio.delete(
        ApplicationsEndpoints.withdrawApplication(applicationId),
      );
      final message = resp.data is Map
          ? (resp.data['message'] as String? ?? 'Application withdrawn.')
          : 'Application withdrawn.';
      return right(message);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // GET /jobs/applications/check/?job_id=
  FutureEither<bool> checkIfApplied(String jobId) async {
    try {
      final resp = await _dio.get(
        ApplicationsEndpoints.checkApplied,
        queryParameters: {'job_id': jobId},
      );
      final applied = resp.data['applied'] as bool? ?? false;
      return right(applied);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // POST /jobs/applications/{id}/screening-answers/submit/
  FutureEither<void> submitScreeningAnswers(
    String applicationId,
    List<Map<String, dynamic>> answers,
  ) async {
    try {
      await _dio.post(
        ApplicationsEndpoints.submitScreeningAnswers(applicationId),
        data: {'answers': answers},
      );
      return right(null);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // GET /jobs/applications/{id}/
  FutureEither<ApplicationDetailModel> getApplicationDetail(String id) =>
      _get(ApplicationsEndpoints.detail(id),
          (data) => ApplicationDetailModel.fromJson(
              data as Map<String, dynamic>));

  // GET /jobs/applications/{id}/screening-answers/
  FutureEither<List<ScreeningAnswerModel>> getScreeningAnswers(String id) =>
      _get(
        ApplicationsEndpoints.screeningAnswers(id),
        (data) => (data is List ? data : const [])
            .cast<Map<String, dynamic>>()
            .map(ScreeningAnswerModel.fromJson)
            .toList(),
      );

  // GET /jobs/applications/{id}/tracker/ — 403 when the plan lacks the
  // tracker; surfaced as code [kPlanLocked].
  FutureEither<ApplicationTrackerModel> getTracker(String id) =>
      _get(ApplicationsEndpoints.tracker(id),
          (data) => ApplicationTrackerModel.fromJson(
              data as Map<String, dynamic>));

  /// GET [path], unwrap `{data: …}`, and map with [parse].
  Future<Either<Failure, T>> _get<T>(
    String path,
    T Function(Object? data) parse,
  ) async {
    try {
      final resp = await _dio.get(path);
      final body = resp.data;
      final data = body is Map<String, dynamic> && body.containsKey('data')
          ? body['data']
          : body;
      return right(parse(data));
    } on DioException catch (e, st) {
      return left(Failure(
        message: ApiError.message(e),
        code: e.response?.statusCode == 403 ? kPlanLocked : ApiError.code(e),
        stackTrace: st,
      ));
    } catch (e, st) {
      // Usually a response-shape mismatch — log it so it shows in Talker.
      talker.handle(e, st, 'Parsing $path failed');
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }
}

/// Failure code: the user's plan doesn't include this feature (HTTP 403).
const kPlanLocked = 'PLAN_LOCKED';
