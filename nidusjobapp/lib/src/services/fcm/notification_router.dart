import 'package:nidusjob_mobile/src/features/applications/view/applied_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/feed/view/feed_view.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/assistant_format.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/view/interview_invitations_view.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/view/invitation_detail_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/recommended_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/messaging/view/messages_view.dart';
import 'package:nidusjob_mobile/src/features/notifications/view/notification_settings_view.dart';
import 'package:nidusjob_mobile/src/features/support/view/support_ticket_view.dart';
import 'package:nidusjob_mobile/src/features/support/view/support_view.dart';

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
      case 'support_ticket_replied':
      case 'support_ticket_status_changed':
      case 'support_ticket_reopened':
      case 'support_ticket_created':
        // FCM data values are strings; the id may be flat or nested.
        final extra = data['additional_data'];
        final raw = data['ticket_id'] ?? (extra is Map ? extra['ticket_id'] : null);
        final id = int.tryParse(raw?.toString() ?? '');
        return id != null
            ? SupportTicketView.pathFor(id)
            : SupportView.routePath;
      case 'job_interview_invitation_sent':
      case 'job_interview_invitation_rescheduled':
      case 'job_interview_invitation_cancelled':
        final extra = data['additional_data'];
        final token = data['token'] ?? (extra is Map ? extra['token'] : null);
        return token is String && token.isNotEmpty
            ? InvitationDetailView.pathFor(token)
            : InterviewInvitationsView.routePath;
      case 'assistant_answers_needed':
      case 'assistant_credits_added':
      case 'assistant_daily_brief':
      case 'assistant_activity':
        final extra = data['additional_data'];
        final link = data['link'] ?? (extra is Map ? extra['link'] : null);
        return assistantPathForLink(link is String ? link : null);
      default:
        return FeedView.routePath;
    }
  }
}
