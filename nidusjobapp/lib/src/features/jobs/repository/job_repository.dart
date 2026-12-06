import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/apply_requirement.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/key_insights_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/match_analysis_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/screening_question_model.dart';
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
    } on DioException catch (e, st) {
      return left(Failure(
        message: ApiError.message(e),
        code: e.response?.statusCode?.toString(),
        stackTrace: st,
      ));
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

  // GET /jobs/posts/?search=&page=&work_mode=
  Future<Either<Failure, ({List<JobModel> jobs, bool hasMore})>> getAllJobs({
    String? search,
    int page = 1,
    String? workMode, // 'remote' — same filter as the web /remote-jobs page
  }) async {
    try {
      final params = <String, dynamic>{'page': page};
      if (search != null && search.isNotEmpty) params['search'] = search;
      if (workMode != null && workMode.isNotEmpty) params['work_mode'] = workMode;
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

  // POST /jobs/applications/apply/ — returns the new application ID
  FutureEither<String> applyToJob({
    required String jobId,
    int? resumeId,
    Uint8List? resumeFileBytes,
    String? resumeFileName,
    String? coverLetterText,
    Uint8List? coverLetterFileBytes,
    String? coverLetterFileName,
  }) async {
    try {
      final formData = FormData.fromMap({
        'job': int.parse(jobId),
        'resume_id': ?resumeId,
        if (resumeFileBytes != null)
          'resume_file': MultipartFile.fromBytes(
            resumeFileBytes,
            filename: resumeFileName ?? 'resume.pdf',
          ),
        if (coverLetterText != null && coverLetterText.isNotEmpty)
          'cover_letter': coverLetterText,
        if (coverLetterFileBytes != null)
          'cover_letter_file': MultipartFile.fromBytes(
            coverLetterFileBytes,
            filename: coverLetterFileName ?? 'cover_letter.pdf',
          ),
      });
      final resp = await _dio.post(JobEndpoints.applyForJob, data: formData);
      final data = resp.data['data'] as Map<String, dynamic>? ?? {};
      final appId = (data['id'] ?? data['application_id'])?.toString() ?? '';
      return right(appId);
    } on DioException catch (e, st) {
      // Profile below the admin-set minimum: say what's missing.
      final refusal = ApplyRequirement.fromRefusal(e);
      if (refusal != null) {
        return left(Failure(
          message: refusal.summary,
          code: 'profile_incomplete',
          data: refusal,
          stackTrace: st,
        ));
      }
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // GET /auth/profile/jobseeker/apply-requirement/
  /// Can the user apply yet? Same gate the apply endpoint enforces.
  FutureEither<ApplyRequirement> getApplyRequirement() async {
    try {
      final resp = await _dio.get(JobEndpoints.applyRequirement);
      final data = resp.data is Map ? resp.data['data'] : null;
      if (data is! Map) {
        return left(const Failure(message: LocalErrors.unexpected));
      }
      return right(ApplyRequirement.fromJson(data.cast<String, dynamic>()));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // GET /jobs/posts/{jobId}/screening-questions/
  FutureEither<List<ScreeningQuestion>> getScreeningQuestions(int jobId) async {
    try {
      final resp = await _dio.get(JobEndpoints.screeningQuestions(jobId));
      final raw = resp.data['data'] as List<dynamic>?
          ?? resp.data as List<dynamic>? ?? [];
      final questions = raw
          .cast<Map<String, dynamic>>()
          .map(ScreeningQuestion.fromJson)
          .toList()
        ..sort((a, b) => a.order.compareTo(b.order));
      return right(questions);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // GET /jobs/posts/?company_id=&page=
  Future<Either<Failure, ({List<JobModel> jobs, bool hasMore})>>
      getJobsByCompany({
    required int companyId,
    int page = 1,
  }) async {
    try {
      final resp = await _dio.get(
        JobEndpoints.allJobs,
        queryParameters: {'company_id': companyId, 'page': page},
      );
      final body = resp.data as Map<String, dynamic>;
      final data = (body['data'] as List<dynamic>?) ?? [];
      final pagination = body['pagination'] as Map<String, dynamic>?;
      final hasMore = pagination?['next'] != null;
      final jobs = data
          .cast<Map<String, dynamic>>()
          .map((j) => JobModel.fromSavedJob(
              {...j, 'is_saved': (j['is_saved'] as bool?) ?? false}))
          .toList();
      return right((jobs: jobs, hasMore: hasMore));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // POST /ai/cover-letter/generate-from-profile/
  FutureEither<String> generateCoverLetter(String jobId,
      {String? additionalInfo}) async {
    try {
      final body = <String, dynamic>{'job_id': jobId};
      if (additionalInfo != null && additionalInfo.isNotEmpty) {
        body['additional_info'] = additionalInfo;
      }
      final resp = await _dio.post(
        JobEndpoints.generateCoverLetter,
        data: body,
      );
      final text = resp.data['cover_letter'] as String?;
      if (text == null || text.trim().isEmpty) {
        return left(const Failure(
            message: 'Failed to generate cover letter. Please try again.'));
      }
      return right(text);
    } on DioException catch (e, st) {
      if (e.response?.statusCode == 403) {
        return left(const Failure(
          message:
              'You do not have enough AI credits for this. Upgrade your plan or purchase credits.',
          code: 'INSUFFICIENT_CREDITS',
        ));
      }
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // POST /ai/cover-letter/generate-from-resume/ — uses primary saved resume
  FutureEither<String> generateCoverLetterFromPrimary(String jobId,
      {String? additionalInfo}) async {
    try {
      final body = <String, dynamic>{'job_id': jobId};
      if (additionalInfo != null && additionalInfo.isNotEmpty) {
        body['additional_info'] = additionalInfo;
      }
      final resp = await _dio.post(
        JobEndpoints.generateCoverLetterFromPrimary,
        data: body,
      );
      final text = resp.data['cover_letter'] as String?;
      if (text == null || text.trim().isEmpty) {
        return left(const Failure(
            message: 'Failed to generate cover letter. Please try again.'));
      }
      return right(text);
    } on DioException catch (e, st) {
      if (e.response?.statusCode == 403) {
        return left(const Failure(
          message:
              'You do not have enough AI credits for this. Upgrade your plan or purchase credits.',
          code: 'INSUFFICIENT_CREDITS',
        ));
      }
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // POST /ai/cover-letter/generate/ — uses an uploaded resume file
  FutureEither<String> generateCoverLetterWithFile(
      String jobId, Uint8List fileBytes, String filename,
      {String? additionalInfo}) async {
    try {
      final formData = FormData.fromMap({
        'job_id': jobId,
        'resume_file': MultipartFile.fromBytes(fileBytes, filename: filename),
        if (additionalInfo != null && additionalInfo.isNotEmpty)
          'additional_info': additionalInfo,
      });
      final resp = await _dio.post(
        JobEndpoints.generateCoverLetterWithFile,
        data: formData,
      );
      final text = resp.data['cover_letter'] as String?;
      if (text == null || text.trim().isEmpty) {
        return left(const Failure(
            message: 'Failed to generate cover letter. Please try again.'));
      }
      return right(text);
    } on DioException catch (e, st) {
      if (e.response?.statusCode == 403) {
        return left(const Failure(
          message:
              'You do not have enough AI credits for this. Upgrade your plan or purchase credits.',
          code: 'INSUFFICIENT_CREDITS',
        ));
      }
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // POST /ai/resume-builder/generate/
  // Consumes an AI credit and returns the structured resume data map.
  // Kept separate from renderResumePdf so a retry after PDF failure
  // does not re-charge the user.
  FutureEither<Map<String, dynamic>> generateResumeData(String jobId) async {
    try {
      final resp = await _dio.post(
        JobEndpoints.generateAiResume,
        data: {'job_id': jobId},
      );
      final data = resp.data['data'] as Map<String, dynamic>?;
      if (data == null) {
        return left(const Failure(
            message: 'Failed to generate resume data. Please try again.'));
      }
      return right(data);
    } on DioException catch (e, st) {
      if (e.response?.statusCode == 403) {
        return left(const Failure(
          message:
              'You do not have enough AI credits for this. Upgrade your plan or purchase credits.',
          code: 'INSUFFICIENT_CREDITS',
        ));
      }
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // POST /ai/resume-builder/generate-pdf/
  // Renders already-generated resume data to PDF bytes. Does not consume a credit.
  // [template] is a ResumeTemplate id (default: minimal); [photo] a base64
  // data URL, used by the photo templates.
  FutureEither<Uint8List> renderResumePdf(Map<String, dynamic> resumeData,
      {String? template, String? photo}) async {
    try {
      final pdfResp = await _dio.post(
        JobEndpoints.generateAiResumePdf,
        data: {
          'data': resumeData,
          'template': ?template,
          'photo': ?photo,
        },
        options: Options(responseType: ResponseType.bytes),
      );
      return right(Uint8List.fromList(pdfResp.data as List<int>));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // GET /jobs/posts/{jobId}/key-insights/
  FutureEither<KeyInsightsModel> getKeyInsights(int jobId) async {
    try {
      final resp = await _dio.get(JobEndpoints.keyInsights(jobId));
      return right(
          KeyInsightsModel.fromJson(resp.data as Map<String, dynamic>));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // POST /ai/resume-matcher/match/
  FutureEither<MatchAnalysisModel> runMatchAnalysis(int jobId) async {
    try {
      final resp = await _dio.post(
        JobEndpoints.matchAnalysis,
        data: {'job_id': jobId},
      );
      return right(
          MatchAnalysisModel.fromJson(resp.data as Map<String, dynamic>));
    } on DioException catch (e, st) {
      if (e.response?.statusCode == 403) {
        return left(const Failure(
          message:
              "You've used all your AI Match Analysis for this billing cycle. Upgrade your plan for more.",
          code: 'QUOTA_EXCEEDED',
        ));
      }
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // POST /jobs/external-links/track-click/
  Future<void> trackExternalLinkClick(String jobId, String externalUrl) async {
    try {
      await _dio.post(JobEndpoints.trackExternalLink, data: {
        'external_url': externalUrl,
        'purpose': 'job_application',
        'job_id': int.tryParse(jobId),
        'context_data': {'source': 'job_detail_page', 'device': 'mobile'},
      });
    } catch (_) {
      // Non-critical analytics — swallow errors silently
    }
  }

  // POST /auth/reports/job-post/
  // Field names / reason codes must match the web (ReportJobPostPayload):
  // job_id, reason (spam|scam|…|other), description (required, ≥ 10 chars).
  FutureEither<void> reportJob({
    required int jobId,
    required String reason,
    required String description,
  }) async {
    try {
      await _dio.post(JobEndpoints.reportJob, data: {
        'job_id': jobId,
        'reason': reason,
        'description': description,
      });
      return right(null);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // POST /auth/reports/employer-profile/
  // Matches web ReportEmployerProfilePayload: employer_id, reason, description.
  FutureEither<void> reportEmployer({
    required int employerId,
    required String reason,
    required String description,
  }) async {
    try {
      await _dio.post(JobEndpoints.reportEmployer, data: {
        'employer_id': employerId,
        'reason': reason,
        'description': description,
      });
      return right(null);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // GET /jobs/categories/
  FutureEither<List<Map<String, dynamic>>> getCategories() async {
    try {
      final resp = await _dio.get(JobEndpoints.categories);
      final raw = resp.data;
      List<dynamic> list;
      if (raw is List) {
        list = raw;
      } else if (raw is Map<String, dynamic>) {
        // Live shape: {data: {categories: [...], predefined: [...]}}
        final data = raw['data'];
        if (data is List) {
          list = data;
        } else if (data is Map<String, dynamic>) {
          list = (data['categories'] as List<dynamic>?) ??
              (data['predefined'] as List<dynamic>?) ??
              [];
        } else {
          list = (raw['results'] as List<dynamic>?) ?? [];
        }
      } else {
        list = [];
      }
      return right(list.whereType<Map<String, dynamic>>().toList());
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
      getRecommendedJobs({String? search, int page = 1, int? pageSize}) async {
    try {
      final params = <String, dynamic>{'page': page};
      if (pageSize != null) params['page_size'] = pageSize;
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
}
