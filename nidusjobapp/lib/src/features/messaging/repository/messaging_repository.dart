import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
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
}
