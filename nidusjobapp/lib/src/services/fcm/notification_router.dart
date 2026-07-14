import 'package:nidusjob_mobile/src/features/applications/view/applied_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/feed/view/feed_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/recommended_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/messaging/view/messages_view.dart';
import 'package:nidusjob_mobile/src/features/notifications/view/notification_settings_view.dart';

/// Maps a notification's [data] payload to a GoRouter route path.
///
/// The backend sends `notification_type` inside the FCM data payload so the
/// app can navigate to the right screen when the user taps the notification.
/// Chat message pushes use `type: "chat_message"` instead.
class NotificationRouter {
  static String routeFor(Map<String, dynamic> data) {
    // Chat message FCM uses `type` key, not `notification_type`.
    if (data['type'] == 'chat_message') {
      return MessagesView.routePath;
    }

    final type = data['notification_type'] as String? ?? '';
    switch (type) {
      case 'new_job_match':
      case 'job_alert':
        return RecommendedJobsView.routePath;
      case 'application_status_update':
      case 'application_accepted':
      case 'interview_scheduled_notification':
      case 'interview_scheduled':
        return AppliedJobsView.routePath;
      case 'discount_coupon':
      case 'plan_expiry':
        return NotificationSettingsView.routePath;
      default:
        return FeedView.routePath;
    }
  }
}
