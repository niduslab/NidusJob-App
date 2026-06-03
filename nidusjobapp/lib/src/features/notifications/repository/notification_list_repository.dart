import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/notifications/model/notification_model.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/utils/api_error.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';

class _NotificationListEndpoints {
  static const list = '/jobs/notifications/';
  static String single(int id) => '/jobs/notifications/$id/';
  static const markAllRead = '/jobs/notifications/mark-all-read/';
  static const deleteAll = '/jobs/notifications/delete-all/';
}

class NotificationListRepository {
  final Dio _dio;
  const NotificationListRepository({required Dio dio}) : _dio = dio;

  FutureEither<({List<NotificationModel> items, int unread, bool hasMore})>
      getNotifications({int page = 1, int pageSize = 20}) async {
    try {
      final resp = await _dio.get(
        _NotificationListEndpoints.list,
        queryParameters: {'page': page, 'page_size': pageSize},
      );
      final data = resp.data as Map<String, dynamic>;
      final items = (data['data'] as List<dynamic>? ?? [])
          .map((e) =>
              NotificationModel.fromJson(e as Map<String, dynamic>))
          .toList();
      final stats = data['stats'] as Map<String, dynamic>? ?? {};
      final pagination =
          data['pagination'] as Map<String, dynamic>? ?? {};
      final unread = (stats['unread'] as int?) ?? 0;
      final hasMore = pagination['next'] != null;
      return right((items: items, unread: unread, hasMore: hasMore));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<void> markRead(int id) async {
    try {
      await _dio.patch(
        _NotificationListEndpoints.single(id),
        data: {'is_read': true},
      );
      return right(null);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<void> markAllRead() async {
    try {
      await _dio.post(_NotificationListEndpoints.markAllRead, data: {});
      return right(null);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<void> delete(int id) async {
    try {
      await _dio.delete(_NotificationListEndpoints.single(id));
      return right(null);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<void> deleteAll() async {
    try {
      await _dio.delete(_NotificationListEndpoints.deleteAll);
      return right(null);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }
}
