import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/verification/model/verification_model.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/utils/api_error.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';
import 'package:nidusjob_mobile/src/utils/talker.dart';

class VerificationEndpoints {
  const VerificationEndpoints._();

  static const base = '/auth/verification/jobseeker/';
  static const documents = '${base}documents/';
  static String document(int id) => '$documents$id/';
  static const submit = '${base}submit/';
  static const resubmit = '${base}resubmit/';
}

/// Every endpoint returns the full verification object in `data`.
class VerificationRepository {
  final Dio _dio;

  const VerificationRepository({required Dio dio}) : _dio = dio;

  FutureEither<VerificationModel> get() =>
      _call(() => _dio.get(VerificationEndpoints.base));

  /// identity_document_type, is_licensed_professional, credential_issuer,
  /// credential_id, social_profile_url.
  FutureEither<VerificationModel> updateSettings(Map<String, dynamic> fields) =>
      _call(() => _dio.patch(VerificationEndpoints.base, data: fields));

  /// New file into a slot ([docType]), or a replacement for an existing
  /// document / admin-requested slot ([documentId]).
  FutureEither<VerificationModel> upload(
    PlatformFile file, {
    String? docType,
    int? documentId,
  }) =>
      _call(() async {
        final form = FormData.fromMap({
          'file': file.path != null
              ? await MultipartFile.fromFile(file.path!, filename: file.name)
              : MultipartFile.fromBytes(file.bytes ?? const [],
                  filename: file.name),
          'doc_type': ?docType,
          if (documentId != null) 'document_id': '$documentId',
        });
        return _dio.post(VerificationEndpoints.documents, data: form);
      });

  FutureEither<VerificationModel> deleteDocument(int id) =>
      _call(() => _dio.delete(VerificationEndpoints.document(id)));

  FutureEither<VerificationModel> submit() =>
      _call(() => _dio.post(VerificationEndpoints.submit));

  FutureEither<VerificationModel> resubmit() =>
      _call(() => _dio.post(VerificationEndpoints.resubmit));

  Future<Either<Failure, VerificationModel>> _call(
    Future<Response<dynamic>> Function() run,
  ) async {
    try {
      final resp = await run();
      final body = resp.data as Map<String, dynamic>;
      final data = body['data'] is Map<String, dynamic>
          ? body['data'] as Map<String, dynamic>
          : body;
      return right(VerificationModel.fromJson(data));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      talker.handle(e, st, 'Verification response parse failed');
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }
}
