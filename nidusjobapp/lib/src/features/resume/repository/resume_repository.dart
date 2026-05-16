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

  FutureEither<ResumeModel> uploadResume(String filePath) async {
    try {
      final fileName = filePath.split(RegExp(r'[/\\]')).last;
      final formData = FormData.fromMap({
        'resume_file':
            await MultipartFile.fromFile(filePath, filename: fileName),
      });
      final res = await _dio.post(ResumeEndpoints.resumes, data: formData);
      final data = (res.data['data'] ?? res.data) as Map<String, dynamic>;
      return right(ResumeModel.fromJson(data));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<ResumeModel> setPrimary(int resumeId) async {
    try {
      final res = await _dio.patch(
        ResumeEndpoints.resumes,
        data: {'resume_id': resumeId, 'is_primary': true},
      );
      final data = (res.data['data'] ?? res.data) as Map<String, dynamic>;
      return right(ResumeModel.fromJson(data));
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
}
