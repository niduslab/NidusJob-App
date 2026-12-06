import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/resume/model/resume_model.dart';
import 'package:nidusjob_mobile/src/features/resume/repository/endpoints.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/utils/api_error.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';

class ResumeRepository {
  final Dio _dio;

  const ResumeRepository({required Dio dio}) : _dio = dio;

  FutureEither<List<ResumeModel>> getResumes() async {
    try {
      final res = await _dio.get(ResumeEndpoints.resumes);
      final list = res.data['data'] as List<dynamic>;
      return right(list
          .cast<Map<String, dynamic>>()
          .map(ResumeModel.fromJson)
          .toList());
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  /// Scores the resume now (also upgrades old-version scores). Can take a
  /// while server-side, so the timeout is raised like on web.
  /// The resume file's bytes, for the slot (1–3).
  FutureEither<Uint8List> downloadResume(int slot) async {
    try {
      final res = await _dio.get<List<int>>(
        ResumeEndpoints.download(slot),
        options: Options(responseType: ResponseType.bytes),
      );
      final bytes = res.data;
      if (bytes == null || bytes.isEmpty) {
        return left(const Failure(message: 'The file came back empty.'));
      }
      return right(Uint8List.fromList(bytes));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<ResumeModel> checkAts(int resumeId, {bool force = false}) async {
    try {
      final res = await _dio.post(
        ResumeEndpoints.atsCheck,
        data: {'resume_id': resumeId, 'force': force},
        options: Options(receiveTimeout: const Duration(seconds: 60)),
      );
      final body = res.data as Map<String, dynamic>;
      return right(ResumeModel.fromJson(
          (body['data'] as Map<String, dynamic>?) ?? body));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<void> uploadResume(String filePath) async {
    try {
      final fileName = filePath.split(RegExp(r'[/\\]')).last;
      final formData = FormData.fromMap({
        'resume_file':
            await MultipartFile.fromFile(filePath, filename: fileName),
      });
      await _dio.post(ResumeEndpoints.resumes, data: formData);
      return right(null);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<void> setPrimary(int resumeId) async {
    try {
      await _dio.patch(
        ResumeEndpoints.resumes,
        queryParameters: {'resume_id': resumeId},
        data: {'set_as_primary': true},
      );
      return right(null);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<void> deleteResume(int slot) async {
    try {
      await _dio.delete(
        ResumeEndpoints.resumes,
        data: {'slot': slot},
      );
      return right(null);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<void> updateTitle(int resumeId, String displayName) async {
    try {
      await _dio.patch(
        ResumeEndpoints.resumes,
        data: {'resume_id': resumeId, 'display_name': displayName},
      );
      return right(null);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // Upload raw PDF bytes as a new resume slot and return the saved ResumeModel.
  // Used by the AI resume tailoring flow to attach the generated PDF to an application.
  FutureEither<ResumeModel> uploadResumeBytesAndGetId(
      Uint8List bytes, String filename) async {
    try {
      final formData = FormData.fromMap({
        'resume_file': MultipartFile.fromBytes(bytes, filename: filename),
      });
      final uploadRes =
          await _dio.post(ResumeEndpoints.resumes, data: formData);

      // Try to parse the new resume directly from the upload response
      if (uploadRes.data is Map<String, dynamic>) {
        final body = uploadRes.data as Map<String, dynamic>;
        if (body['data'] is Map<String, dynamic>) {
          return right(
              ResumeModel.fromJson(body['data'] as Map<String, dynamic>));
        }
      }

      // Fallback: re-fetch the list and return the most recently uploaded entry
      final listRes = await _dio.get(ResumeEndpoints.resumes);
      final list =
          (listRes.data['data'] as List).cast<Map<String, dynamic>>();
      if (list.isEmpty) {
        return left(const Failure(
            message:
                'Resume uploaded but could not retrieve its ID. Please select it manually.'));
      }
      DateTime parseDate(Map<String, dynamic> m) {
        final s = (m['uploaded_at'] ?? m['created_at']) as String?;
        return s != null ? DateTime.tryParse(s) ?? DateTime(0) : DateTime(0);
      }
      final latest = list
          .reduce((a, b) => parseDate(a).isAfter(parseDate(b)) ? a : b);
      return right(ResumeModel.fromJson(latest));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

}
