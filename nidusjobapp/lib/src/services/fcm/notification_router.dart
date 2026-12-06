import 'dart:convert';

import 'package:nidusjob_mobile/src/features/applications/view/application_tracker_view.dart';
import 'package:nidusjob_mobile/src/features/applications/view/applied_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/feed/view/feed_view.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/assistant_format.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/view/interview_invitations_view.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/view/invitation_detail_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_loader_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/recommended_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/messaging/view/messages_view.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/plans_view.dart';
import 'package:nidusjob_mobile/src/features/support/view/support_ticket_view.dart';
import 'package:nidusjob_mobile/src/features/support/view/support_view.dart';

/// Where a notification leads, for both a push tap and a tap in the
/// notifications list. Mirrors the web's useNotificationRedirect.
class NotificationRouter {
  /// Push tap. FCM data values are strings: nested objects (`job`,
  /// `application`, `additional_data`) may arrive as JSON text. Anything
  /// unknown opens the feed.
  static String routeFor(Map<String, dynamic> data) {
    // Chat message FCM uses `type` key, not `notification_type`.
    if (data['type'] == 'chat_message') return MessagesView.routePath;

    final extra = _map(data['additional_data']);
    final job = _map(data['job']);
    final application = _map(data['application']);
    return pathFor(
          data['notification_type'] as String? ?? '',
          ticketId: _int(data['ticket_id'] ?? extra?['ticket_id']),
          invitationToken: _str(data['token'] ?? extra?['token']),
          link: _str(data['link'] ?? extra?['link']),
          applicationId: _str(application?['id'] ??
              data['application_id'] ??
              extra?['application_id']),
          jobRef: _str(job?['job_slug'] ?? job?['id'] ?? data['job_id']),
        ) ??
        FeedView.routePath;
  }

  /// The page for a notification [type], or null when it leads nowhere.
  static String? pathFor(
    String type, {
    int? ticketId,
    String? invitationToken,
    String? link,
    String? applicationId,
    String? jobRef,
  }) {
    switch (type) {
      // Application events (incl. the anti-ghosting tracker ones): that
      // application's live tracker, else the applied-jobs list.
      case 'application_resume_viewed':
      case 'job_activity_stale':
      case 'job_closed':
      case 'profile_viewed':
      case 'application_rejected':
      case 'silver_candidate_status':
      case 'application_status_update':
      case 'application_accepted':
      case 'interview_scheduled_notification':
      case 'interview_scheduled':
        return applicationId != null
            ? ApplicationTrackerView.pathFor(applicationId)
            : AppliedJobsView.routePath;
      case 'new_job_match':
      case 'job_alert':
        return jobRef != null
            ? JobLoaderView.pathFor(jobRef)
            : RecommendedJobsView.routePath;
      case 'discount_coupon':
      case 'plan_expiry':
        return PlansView.routePath;
      case 'support_ticket_replied':
      case 'support_ticket_status_changed':
      case 'support_ticket_reopened':
      case 'support_ticket_created':
        return ticketId != null
            ? SupportTicketView.pathFor(ticketId)
            : SupportView.routePath;
      case 'job_interview_invitation_sent':
      case 'job_interview_invitation_rescheduled':
      case 'job_interview_invitation_cancelled':
        return invitationToken != null
            ? InvitationDetailView.pathFor(invitationToken)
            : InterviewInvitationsView.routePath;
      // Nijo: answers needed, credits added, daily brief, activity.
      case 'assistant_answers_needed':
      case 'assistant_credits_added':
      case 'assistant_daily_brief':
      case 'assistant_activity':
        return assistantPathForLink(link);
      default:
        return null;
    }
  }

  static Map<String, dynamic>? _map(Object? v) {
    if (v is Map) return v.cast<String, dynamic>();
    if (v is String && v.trimLeft().startsWith('{')) {
      try {
        final decoded = jsonDecode(v);
        if (decoded is Map) return decoded.cast<String, dynamic>();
      } catch (_) {}
    }
    return null;
  }

  static String? _str(Object? v) {
    final s = v?.toString().trim();
    return s == null || s.isEmpty || s == 'null' ? null : s;
  }

  static int? _int(Object? v) => int.tryParse(v?.toString() ?? '');
}
