import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/cv_scan/model/parsed_cv.dart';
import 'package:nidusjob_mobile/src/features/cv_scan/repository/endpoints.dart';
import 'package:nidusjob_mobile/src/features/cv_scan/service/text_pdf_builder.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/utils/api_error.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';

class CvScanRepository {
  final Dio _dio;
  const CvScanRepository({required Dio dio}) : _dio = dio;

  /// OCR text → text-layer PDF → existing file-parse endpoint → structured JSON.
  FutureEither<ParsedCv> parseCvText(String text) async {
    try {
      final pdfBytes = await TextPdfBuilder.build(text);
      final form = FormData.fromMap({
        'cv_file': MultipartFile.fromBytes(pdfBytes, filename: 'scanned_cv.pdf'),
      });
      final res = await _dio.post(CvScanEndpoints.parseCv, data: form);
      final data = (res.data['data'] ?? res.data) as Map<String, dynamic>;
      return right(ParsedCv.fromJson(data));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }
}
