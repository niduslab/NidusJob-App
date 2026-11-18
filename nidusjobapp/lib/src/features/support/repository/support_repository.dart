import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/support/model/support_ticket_model.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/utils/api_error.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';

import 'endpoints.dart';

class SupportRepository {
  final Dio _dio;

  const SupportRepository({required Dio dio}) : _dio = dio;

  // GET /support/tickets/?status=&page=
  Future<Either<Failure, ({List<SupportTicketModel> tickets, bool hasMore})>>
      getTickets({String? status, int page = 1}) async {
    try {
      final resp = await _dio.get(
        SupportEndpoints.tickets,
        queryParameters: {'page': page, 'status': ?status},
      );
      final body = resp.data;
      List<dynamic> raw = const [];
      bool hasMore = false;
      if (body is Map<String, dynamic>) {
        raw = (body['data'] ?? body['results']) as List<dynamic>? ?? const [];
        final p = body['pagination'] as Map<String, dynamic>?;
        final totalPages = (p?['total_pages'] as num?)?.toInt();
        hasMore = totalPages != null ? page < totalPages : p?['next'] != null;
      } else if (body is List) {
        raw = body;
      }
      final tickets = raw
          .cast<Map<String, dynamic>>()
          .map(SupportTicketModel.fromJson)
          .toList();
      return right((tickets: tickets, hasMore: hasMore));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // GET /support/tickets/unread-count/ → {count}: tickets with a support
  // reply the user hasn't opened yet (web nav badge).
  FutureEither<int> getUnreadCount() async {
    try {
      final resp = await _dio.get(SupportEndpoints.unreadCount);
      final body = resp.data;
      num? count;
      if (body is Map<String, dynamic>) {
        final data = body['data'];
        count = (body['count'] ??
            (data is Map<String, dynamic> ? data['count'] : null)) as num?;
      }
      return right(count?.toInt() ?? 0);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // GET /support/tickets/{id}/ — also marks the ticket read server-side.
  FutureEither<SupportTicketModel> getTicket(int id) =>
      _detailCall(() => _dio.get(SupportEndpoints.ticket(id)));

  // POST /support/tickets/ (multipart)
  FutureEither<SupportTicketModel> createTicket({
    required String subject,
    required String category,
    required String description,
    List<PlatformFile> files = const [],
  }) =>
      _detailCall(() async => _dio.post(
            SupportEndpoints.tickets,
            data: await _formData(
              {
                'subject': subject,
                'category': category,
                'description': description,
              },
              files,
            ),
          ));

  // POST /support/tickets/{id}/replies/ (multipart). Replying to a resolved
  // ticket reopens it server-side.
  FutureEither<SupportTicketModel> addReply(
    int id, {
    required String body,
    List<PlatformFile> files = const [],
  }) =>
      _detailCall(() async => _dio.post(
            SupportEndpoints.replies(id),
            data: await _formData({'body': body}, files),
          ));

  // POST /support/tickets/{id}/reopen/
  FutureEither<SupportTicketModel> reopen(int id) =>
      _detailCall(() => _dio.post(SupportEndpoints.reopen(id)));

  /// Every detail-returning endpoint wraps the ticket in `data`.
  Future<Either<Failure, SupportTicketModel>> _detailCall(
    Future<Response<dynamic>> Function() call,
  ) async {
    try {
      final resp = await call();
      final body = resp.data as Map<String, dynamic>;
      final data = (body['data'] as Map<String, dynamic>?) ?? body;
      return right(SupportTicketModel.fromJson(data));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  /// Backend reads repeated `attachments` keys, one per file.
  Future<FormData> _formData(
    Map<String, String> fields,
    List<PlatformFile> files,
  ) async {
    final form = FormData.fromMap(fields);
    for (final f in files) {
      final part = f.path != null
          ? await MultipartFile.fromFile(f.path!, filename: f.name)
          : MultipartFile.fromBytes(f.bytes ?? const [], filename: f.name);
      form.files.add(MapEntry('attachments', part));
    }
    return form;
  }
}
