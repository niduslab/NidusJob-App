import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/assistant_models.dart';
import 'package:nidusjob_mobile/src/features/resume/repository/endpoints.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/utils/api_error.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';

import 'endpoints.dart';

/// A CV uploaded from the chat's paperclip.
typedef UploadedCv = ({int? id, String name, String file});

class AssistantRepository {
  final Dio _dio;

  const AssistantRepository({required Dio dio}) : _dio = dio;

  /// One message may run several tools on the server (3–40 s), well past the
  /// default timeout (web uses 120 s too).
  static const _long = Duration(seconds: 120);

  // GET /assistant/access/
  FutureEither<AssistantAccess> getAccess() => _call(() async {
        final resp = await _dio.get(AssistantEndpoints.access);
        return AssistantAccess.fromJson(_data(resp));
      });

  // POST /assistant/chat/ {message, conversation_id?, resume_id?}
  FutureEither<AssistantChatResponse> send({
    required String message,
    int? conversationId,
    int? resumeId,
  }) =>
      _call(() async {
        final resp = await _dio.post(
          AssistantEndpoints.chat,
          data: {
            'message': message,
            'conversation_id': ?conversationId,
            'resume_id': ?resumeId,
          },
          options: Options(receiveTimeout: _long, sendTimeout: _long),
        );
        return AssistantChatResponse.fromJson(_data(resp));
      });

  // GET /assistant/conversations/
  FutureEither<List<AssistantConversationSummary>> getConversations() =>
      _call(() async {
        final resp = await _dio.get(AssistantEndpoints.conversations);
        final raw = (resp.data is Map ? resp.data['data'] : resp.data);
        return raw is List
            ? raw
                .whereType<Map>()
                .map((m) => AssistantConversationSummary.fromJson(
                    m.cast<String, dynamic>()))
                .toList()
            : <AssistantConversationSummary>[];
      });

  // GET /assistant/conversations/{id}/
  FutureEither<AssistantConversation> getConversation(int id) =>
      _call(() async {
        final resp = await _dio.get(AssistantEndpoints.conversation(id));
        return AssistantConversation.fromJson(_data(resp));
      });

  // DELETE /assistant/conversations/{id}/ (archives it)
  FutureEither<void> deleteConversation(int id) => _call(() async {
        await _dio.delete(AssistantEndpoints.conversation(id));
      });

  /// POST /assistant/actions/{id}/confirm|cancel/ → the action's new status.
  /// 409 = already decided elsewhere; the body still carries the action.
  FutureEither<AssistantActionStatus> decide(int actionId, bool confirm) async {
    try {
      final resp = await _dio.post(
        AssistantEndpoints.decide(actionId, confirm ? 'confirm' : 'cancel'),
        options: Options(receiveTimeout: _long),
      );
      return right(_str(_data(resp)['status'], 'done'));
    } on DioException catch (e, st) {
      if (e.response?.statusCode == 409) {
        final body = e.response?.data;
        final legacy = body is Map ? body['_legacy'] : null;
        final data = legacy is Map ? legacy['data'] : null;
        return right(_str(data is Map ? data['status'] : null, 'done'));
      }
      return left(_failure(e, st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  /// Uploads a CV into the user's CV slots (same endpoint as the Resume
  /// page) so it can be sent with a message as `resume_id`.
  FutureEither<UploadedCv> uploadCv(
    String path,
    String filename, {
    void Function(double progress)? onProgress,
  }) async {
    try {
      final form = FormData.fromMap({
        'resume_file': await MultipartFile.fromFile(path, filename: filename),
      });
      final resp = await _dio.post(
        ResumeEndpoints.resumes,
        data: form,
        options: Options(sendTimeout: _long, receiveTimeout: _long),
        onSendProgress: onProgress == null
            ? null
            : (sent, total) {
                if (total > 0) onProgress(sent / total);
              },
      );
      final data = resp.data is Map ? resp.data['data'] : null;
      Map? created;
      if (data is Map) {
        final list = data['created'];
        created = list is List && list.isNotEmpty && list.first is Map
            ? list.first as Map
            : (data['id'] != null ? data : null);
      }
      final name = _str(created?['display_name'], '').isNotEmpty
          ? _str(created?['display_name'])
          : _str(created?['original_filename'], filename);
      return right((
        id: created?['id'] is num ? (created!['id'] as num).toInt() : null,
        name: name,
        file: _str(created?['original_filename'], filename),
      ));
    } on DioException catch (e, st) {
      final raw = '${e.response?.data}';
      if (raw.contains('No available resume slots')) {
        return left(Failure(
          message: 'Your 3 CV slots are full. Delete one to make room.',
          code: 'slots_full',
          stackTrace: st,
        ));
      }
      return left(_failure(e, st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // ── helpers ──────────────────────────────────────────────────────────────

  static Map<String, dynamic> _data(Response<dynamic> resp) {
    final body = resp.data;
    if (body is Map) {
      final d = body['data'];
      return (d is Map ? d : body).cast<String, dynamic>();
    }
    return const {};
  }

  static String _str(Object? v, [String fallback = '']) {
    final s = v?.toString() ?? '';
    return s.isEmpty ? fallback : s;
  }

  /// [Failure.code] carries the HTTP status ("403", "429") so the view can
  /// tell "no access" / "out of messages" from a network error.
  static Failure _failure(DioException e, StackTrace st) => Failure(
        message: ApiError.message(e),
        code: e.response?.statusCode?.toString(),
        stackTrace: st,
      );

  Future<Either<Failure, T>> _call<T>(Future<T> Function() run) async {
    try {
      return right(await run());
    } on DioException catch (e, st) {
      return left(_failure(e, st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }
}
