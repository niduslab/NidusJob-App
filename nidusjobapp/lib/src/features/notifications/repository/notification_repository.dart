import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/notifications/model/notification_preferences_model.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/utils/api_error.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';

import 'endpoints.dart';

// API: GET /jobs/notifications/preferences/
// Response: { "success": true, "data": { "id": 1, "receive_email_notifications": true,
//   "receive_push_notifications": true, "quiet_hours_enabled": false,
//   "quiet_hours_start": null, "quiet_hours_end": null,
//   "disallowed_notification_types": [] } }
//
// API: POST /jobs/notifications/preferences/
// Body: same fields as above (partial update supported)
// Response: same shape as GET

class NotificationRepository {
  final Dio _dio;
  const NotificationRepository({required Dio dio}) : _dio = dio;

  FutureEither<NotificationPreferencesModel> getPreferences() async {
    try {
      final resp = await _dio.get(NotificationEndpoints.preferences);
      final data = resp.data['data'] as Map<String, dynamic>;
      return right(NotificationPreferencesModel.fromJson(data));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<NotificationPreferencesModel> updatePreferences(
      NotificationPreferencesModel prefs) async {
    try {
      final resp = await _dio.post(
        NotificationEndpoints.preferences,
        data: prefs.toJson(),
      );
      final data = resp.data['data'] as Map<String, dynamic>;
      return right(NotificationPreferencesModel.fromJson(data));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }
}
