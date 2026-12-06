import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/assistant_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/autopilot_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_extras_models.dart';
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

  /// Code on the failure when the stream broke after it had started: the
  /// turn still finishes on the server, so the chat should be reloaded.
  static const interrupted = 'stream_interrupted';

  /// Sends a message and reports Nijo's progress live through [onEvent]
  /// (tool steps, then the answer's words). Falls back to [send] when
  /// streaming can't start (older server, a refusal such as "out of
  /// messages", an expired session) so errors look exactly as before.
  FutureEither<AssistantChatResponse> sendLive({
    required String message,
    int? conversationId,
    int? resumeId,
    required void Function(AssistantLiveEvent event) onEvent,
  }) async {
    Future<Either<Failure, AssistantChatResponse>> plain() => send(
        message: message, conversationId: conversationId, resumeId: resumeId);

    Response<ResponseBody> resp;
    try {
      resp = await _dio.post<ResponseBody>(
        AssistantEndpoints.chatStream,
        data: {
          'message': message,
          'conversation_id': ?conversationId,
          'resume_id': ?resumeId,
        },
        options: Options(
          responseType: ResponseType.stream,
          headers: {'Accept': 'text/event-stream'},
          receiveTimeout: _long,
          sendTimeout: _long,
        ),
      );
    } catch (_) {
      return plain();
    }
    final body = resp.data;
    final type = resp.headers.value(Headers.contentTypeHeader) ?? '';
    if (resp.statusCode != 200 || body == null || !type.contains('text/event-stream')) {
      return plain();
    }

    AssistantChatResponse? done;
    String? failure;
    void handle(String block) {
      final data = block
          .split('\n')
          .where((l) => l.startsWith('data:'))
          .map((l) => l.substring(5).trim())
          .join();
      if (data.isEmpty) return;
      Object? event;
      try {
        event = jsonDecode(data);
      } catch (_) {
        return;
      }
      if (event is! Map) return;
      switch (event['type']) {
        case 'done':
          final d = event['data'];
          if (d is Map) {
            done = AssistantChatResponse.fromJson(d.cast<String, dynamic>());
          }
        case 'error':
          failure = _str(event['detail'],
              "The assistant couldn't reply. Please try again.");
        case 'step':
          onEvent(LiveStepEvent(
            name: _str(event['name']),
            label: _str(event['label'], _str(event['name'])),
            done: event['state'] == 'done',
            ok: event['ok'] != false,
          ));
        case 'delta':
          final t = event['text'];
          if (t is String && t.isNotEmpty) onEvent(LiveDeltaEvent(t));
        case 'reset':
          onEvent(const LiveResetEvent());
      }
    }

    const dropped = 'The connection dropped while Nijo was answering. '
        'Your answer will appear in a moment.';
    try {
      var buffer = '';
      await for (final chunk in body.stream
          .cast<List<int>>()
          .transform(const Utf8Decoder(allowMalformed: true))) {
        buffer += chunk.replaceAll('\r\n', '\n');
        var cut = buffer.indexOf('\n\n');
        while (cut != -1) {
          handle(buffer.substring(0, cut));
          buffer = buffer.substring(cut + 2);
          cut = buffer.indexOf('\n\n');
        }
      }
      if (buffer.trim().isNotEmpty) handle(buffer);
    } catch (_) {
      return left(const Failure(message: dropped, code: interrupted));
    }
    final result = done;
    if (result != null) return right(result);
    return left(Failure(
      message: failure ?? dropped,
      code: failure == null ? interrupted : null,
    ));
  }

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

  // ── Chat tools ───────────────────────────────────────────────────────────

  /// GET /assistant/search/?q= — what was said, across the user's chats.
  FutureEither<List<AssistantMessageRef>> searchMessages(String q) =>
      _call(() async {
        final resp =
            await _dio.get(AssistantEndpoints.search, queryParameters: {'q': q});
        return AssistantMessageRef.listFrom(resp.data is Map ? resp.data['data'] : null);
      });

  // GET /assistant/pins/
  FutureEither<List<AssistantMessageRef>> getPins() => _call(() async {
        final resp = await _dio.get(AssistantEndpoints.pins);
        return AssistantMessageRef.listFrom(resp.data is Map ? resp.data['data'] : null);
      });

  // POST /assistant/messages/{id}/pin/ {pinned}
  FutureEither<void> pinMessage(int messageId, bool pinned) => _call(() async {
        await _dio.post(AssistantEndpoints.pin(messageId), data: {'pinned': pinned});
      });

  /// POST /assistant/messages/{id}/feedback/ — 👍 / 👎 (null takes it
  /// back); reason and note go with a 👎.
  FutureEither<void> sendFeedback(int messageId, String? rating,
          {String? reason, String? note}) =>
      _call(() async {
        await _dio.post(AssistantEndpoints.feedback(messageId), data: {
          'rating': rating,
          if (reason != null && reason.isNotEmpty) 'reason': reason,
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        });
      });

  // ── Memory & daily brief ─────────────────────────────────────────────────

  FutureEither<NijoMemories> getMemories() => _call(() async {
        final resp = await _dio.get(AssistantEndpoints.memories);
        return NijoMemories.fromJson(_data(resp));
      });

  FutureEither<NijoMemories> addMemory(String text) => _call(() async {
        final resp =
            await _dio.post(AssistantEndpoints.memories, data: {'text': text});
        return NijoMemories.fromJson(_data(resp));
      });

  FutureEither<NijoMemories> deleteMemory(int id) => _call(() async {
        final resp = await _dio.delete(AssistantEndpoints.memory(id));
        return NijoMemories.fromJson(_data(resp));
      });

  FutureEither<NijoMemories> forgetAllMemories() => _call(() async {
        final resp = await _dio
            .delete(AssistantEndpoints.memories, queryParameters: {'all': 1});
        return NijoMemories.fromJson(_data(resp));
      });

  FutureEither<BriefState> getBrief() => _call(() async {
        final resp = await _dio.get(AssistantEndpoints.brief);
        return BriefState.fromJson(_data(resp));
      });

  /// PATCH /assistant/brief/ {enabled?, hour?}
  FutureEither<BriefState> updateBrief({bool? enabled, int? hour}) =>
      _call(() async {
        final resp = await _dio.patch(AssistantEndpoints.brief,
            data: {'enabled': ?enabled, 'hour': ?hour});
        return BriefState.fromJson(_data(resp));
      });

  // ── Interview day & mock interview ───────────────────────────────────────

  /// GET /assistant/interview-day/ — null when no interview is coming up.
  /// GET /assistant/journey/ — Nijo's milestones with the user.
  FutureEither<NijoJourney> getJourney() => _call(() async {
        final resp = await _dio.get(AssistantEndpoints.journey);
        return NijoJourney.fromJson(_data(resp));
      });

  /// POST /assistant/journey/ {seen: [...]} — milestones celebrated.
  FutureEither<void> markJourneySeen(List<String> keys) => _call(() async {
        await _dio.post(AssistantEndpoints.journey, data: {'seen': keys});
      });

  FutureEither<InterviewDay?> getInterviewDay() => _call(() async {
        final resp = await _dio.get(AssistantEndpoints.interviewDay);
        return InterviewDay.fromJson(resp.data is Map ? resp.data['data'] : null);
      });

  /// GET /assistant/mock-interview/?job_id= — questions for that job, or
  /// general ones.
  FutureEither<PracticeSet> getPracticeQuestions({int? jobId}) =>
      _call(() async {
        final resp = await _dio.get(AssistantEndpoints.mockInterview,
            queryParameters: {'job_id': ?jobId});
        return PracticeSet.fromJson(_data(resp));
      });

  /// POST /assistant/mock-interview/ — Nijo rates one answer (uses one
  /// Nijo message).
  FutureEither<AnswerScore> scoreAnswer(
          {required String question, required String answer, int? jobId}) =>
      _call(() async {
        final resp = await _dio.post(
          AssistantEndpoints.mockInterview,
          data: {'question': question, 'answer': answer, 'job_id': ?jobId},
          options: Options(receiveTimeout: const Duration(seconds: 90)),
        );
        return AnswerScore.fromJson(_data(resp));
      });

  // ── Autopilot ────────────────────────────────────────────────────────────

  // GET /assistant/auto-apply/
  FutureEither<AutoApplyData> getAutoApply() => _call(() async {
        final resp = await _dio.get(AssistantEndpoints.autoApply);
        return AutoApplyData.fromJson(_data(resp));
      });

  /// PATCH /assistant/auto-apply/ — one change at a time: `min_match`,
  /// `titles` + `categories`, `daily_limit` / `run_for_days`,
  /// `pause_today`, or `enabled: false` (turning it on is done in chat).
  FutureEither<AutoApplyData> updateAutoApply(Map<String, dynamic> change) =>
      _call(() async {
        final resp = await _dio.patch(AssistantEndpoints.autoApply, data: change);
        return AutoApplyData.fromJson(_data(resp));
      });

  /// PATCH /assistant/auto-apply/proposal/{id}/ — a setting on the waiting
  /// "turn on autopilot?" card (nothing is switched on).
  FutureEither<AutopilotProposal> updateProposal(
          int actionId, Map<String, dynamic> change) =>
      _call(() async {
        final resp =
            await _dio.patch(AssistantEndpoints.proposal(actionId), data: change);
        return AutopilotProposal.fromJson(_data(resp));
      });

  // GET /assistant/held/
  FutureEither<HeldJobsSummary> getHeldJobs() => _call(() async {
        final resp = await _dio.get(AssistantEndpoints.held);
        return HeldJobsSummary.fromJson(_data(resp));
      });

  /// POST /assistant/held/{id}/answer/ — applies with these answers.
  /// 400 = missing / invalid answers (the message says which).
  FutureEither<ApplyAppliedItem> answerHeldJob(
    int holdId,
    List<({int questionId, Object answer})> answers,
  ) =>
      _call(() async {
        final resp = await _dio.post(
          AssistantEndpoints.answerHeld(holdId),
          data: {
            'answers': [
              for (final a in answers)
                {'question_id': a.questionId, 'answer': a.answer},
            ],
          },
          options: Options(receiveTimeout: _long, sendTimeout: _long),
        );
        return ApplyAppliedItem.fromJson(_data(resp));
      });

  // POST /assistant/held/{id}/dismiss/
  FutureEither<void> dismissHeldJob(int holdId) => _call(() async {
        await _dio.post(AssistantEndpoints.dismissHeld(holdId));
      });

  /// GET /assistant/activity/?summary=1 — what waits for the user's OK and
  /// the newest action's id (for the "something new" dot).
  FutureEither<({ActivityCounts? counts, int latestId})> getActivitySummary() =>
      _call(() async {
        final resp = await _dio.get(AssistantEndpoints.activity,
            queryParameters: {'summary': 1});
        final body = resp.data is Map ? resp.data as Map : const {};
        return (
          counts: ActivityCounts.fromJson(body['counts']),
          latestId: (num.tryParse('${body['latest_id']}') ?? 0).toInt(),
        );
      });

  /// GET /assistant/activity/?page=&source=&status=
  FutureEither<({List<AssistantAction> items, bool hasMore, ActivityCounts? counts})>
      getActivity({int page = 1, String? source, String? status}) =>
          _call(() async {
            final resp = await _dio.get(AssistantEndpoints.activity,
                queryParameters: {
                  'page': page,
                  'source': ?source,
                  'status': ?status,
                });
            final body = resp.data is Map ? resp.data as Map : const {};
            final raw = body['data'];
            final items = raw is List
                ? raw
                    .whereType<Map>()
                    .map((m) => AssistantAction.fromJson(m.cast<String, dynamic>()))
                    .toList()
                : <AssistantAction>[];
            final p = body['pagination'];
            final totalPages = p is Map ? (p['total_pages'] as num?)?.toInt() : null;
            return (
              items: items,
              hasMore: totalPages != null && page < totalPages,
              counts: ActivityCounts.fromJson(p is Map ? p['counts'] : null) ??
                  ActivityCounts.fromJson(body['counts']),
            );
          });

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
