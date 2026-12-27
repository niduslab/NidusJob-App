import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/messaging/model/blocked_user_model.dart';
import 'package:nidusjob_mobile/src/features/messaging/model/chat_message_model.dart';
import 'package:nidusjob_mobile/src/features/messaging/model/conversation_model.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/utils/api_error.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';

import 'endpoints.dart';

class MessagingRepository {
  final Dio _dio;
  const MessagingRepository({required Dio dio}) : _dio = dio;

  FutureEither<int> getUnreadCount() async {
    try {
      final resp = await _dio.get(MessagingEndpoints.unreadCount);
      final count =
          (resp.data['data']?['total_unread_count'] as int?) ?? 0;
      return right(count);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<List<ConversationModel>> getConversations({
    int page = 1,
    int pageSize = 50,
  }) async {
    try {
      final resp = await _dio.get(
        MessagingEndpoints.conversations,
        queryParameters: {'page': page, 'page_size': pageSize},
      );
      final list = (resp.data['data'] as List<dynamic>? ?? [])
          .map((e) =>
              ConversationModel.fromJson(e as Map<String, dynamic>))
          .toList();
      return right(list);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<List<ChatMessageModel>> getHistory(
    int otherUserId, {
    int page = 1,
    int pageSize = 100,
  }) async {
    try {
      final resp = await _dio.get(
        MessagingEndpoints.history(otherUserId),
        queryParameters: {'page': page, 'page_size': pageSize},
      );
      final list = (resp.data['data'] as List<dynamic>? ?? [])
          .map((e) =>
              ChatMessageModel.fromJson(e as Map<String, dynamic>))
          .toList();
      return right(list);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<List<ChatMessageModel>> getPinnedMessages(
      int otherUserId) async {
    try {
      final resp =
          await _dio.get(MessagingEndpoints.pinned(otherUserId));
      final list = (resp.data['data'] as List<dynamic>? ?? [])
          .map((e) =>
              ChatMessageModel.fromJson(e as Map<String, dynamic>))
          .toList();
      return right(list);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // ── Chat safety: block / unblock / report ─────────────────────────────

  /// For 404 / 409 and "yourself" errors `detail` is readable. The 409 title
  /// says "Internal Server Error" but the request was handled, so skip it.
  String _safetyMessage(DioException e) {
    final code = e.response?.statusCode;
    final data = e.response?.data;
    if (data is Map<String, dynamic> &&
        (code == 404 || code == 409 || code == 400)) {
      final errors = data['errors'];
      if (errors is Map<String, dynamic> && errors.isNotEmpty) {
        return ApiError.message(e);
      }
      final detail = data['detail'];
      if (detail is String && detail.trim().isNotEmpty) return detail;
    }
    return ApiError.message(e);
  }

  /// POST /auth/blocks/ {user_id}
  FutureEither<void> blockUser(int userId) async {
    try {
      await _dio.post(MessagingEndpoints.blocks, data: {'user_id': userId});
      return right(null);
    } on DioException catch (e, st) {
      return left(Failure(message: _safetyMessage(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  /// DELETE /auth/blocks/{user_id}/ — 200 even when not blocked.
  FutureEither<void> unblockUser(int userId) async {
    try {
      await _dio.delete(MessagingEndpoints.unblock(userId));
      return right(null);
    } on DioException catch (e, st) {
      return left(Failure(message: _safetyMessage(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  /// GET /auth/blocks/ — newest first, not paginated.
  FutureEither<List<BlockedUserModel>> getBlockedUsers() async {
    try {
      final resp = await _dio.get(MessagingEndpoints.blocks);
      final list = (resp.data['data'] as List<dynamic>? ?? [])
          .map((e) => BlockedUserModel.fromJson(e as Map<String, dynamic>))
          .toList();
      return right(list);
    } on DioException catch (e, st) {
      return left(Failure(message: _safetyMessage(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  /// POST /auth/reports/user/ — report a person, or one message they sent
  /// to the reporter (`messageId`). Reporting does not block.
  FutureEither<void> reportUser({
    required int userId,
    int? messageId,
    required String reason,
    String? description,
  }) async {
    try {
      await _dio.post(MessagingEndpoints.reportUser, data: {
        'user_id': userId,
        'message_id': ?messageId,
        'reason': reason,
        if (description != null && description.isNotEmpty)
          'description': description,
      });
      return right(null);
    } on DioException catch (e, st) {
      return left(Failure(message: _safetyMessage(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }
}
