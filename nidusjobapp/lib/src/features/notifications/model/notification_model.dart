class NotificationJobRef {
  final int id;
  final String title;
  final String? company;
  final String? jobSlug;

  const NotificationJobRef({
    required this.id,
    required this.title,
    this.company,
    this.jobSlug,
  });

  factory NotificationJobRef.fromJson(Map<String, dynamic> json) =>
      NotificationJobRef(
        id: (json['id'] as int?) ?? 0,
        title: (json['title'] as String?) ?? '',
        company: json['company'] as String?,
        jobSlug: json['job_slug'] as String?,
      );
}

class NotificationData {
  final String message;
  final NotificationJobRef? job;
  /// Set on `support_ticket_*` notifications (`additional_data.ticket_id`).
  final int? ticketId;
  /// Interview invitation token, when the backend includes it.
  final String? invitationToken;

  /// Web path to open (`additional_data.link`), e.g. `/jobseeker/assistant?c=12`.
  final String? link;

  /// The application an application event is about (`application.id`).
  final String? applicationId;

  const NotificationData({
    required this.message,
    this.job,
    this.ticketId,
    this.invitationToken,
    this.link,
    this.applicationId,
  });

  factory NotificationData.fromJson(Map<String, dynamic> json) {
    final extra = json['additional_data'];
    final application = json['application'];
    final appId = (application is Map ? application['id'] : null) ??
        (extra is Map ? extra['application_id'] : null);
    return NotificationData(
      applicationId: appId?.toString(),
      message: (json['message'] as String?) ?? '',
      job: json['job'] is Map<String, dynamic>
          ? NotificationJobRef.fromJson(json['job'] as Map<String, dynamic>)
          : null,
      ticketId: extra is Map
          ? int.tryParse(extra['ticket_id']?.toString() ?? '')
          : null,
      invitationToken: extra is Map && extra['token'] is String
          ? extra['token'] as String
          : null,
      link: extra is Map && extra['link'] is String
          ? extra['link'] as String
          : null,
    );
  }
}

class NotificationModel {
  final int id;
  final String notificationType;
  final String notificationTypeDisplay;
  final String notificationCategory;
  final NotificationData data;
  final bool isRead;
  final DateTime createdAt;

  const NotificationModel({
    required this.id,
    required this.notificationType,
    required this.notificationTypeDisplay,
    required this.notificationCategory,
    required this.data,
    required this.isRead,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) =>
      NotificationModel(
        id: (json['id'] as int?) ?? 0,
        notificationType: (json['notification_type'] as String?) ?? '',
        notificationTypeDisplay:
            (json['notification_type_display'] as String?) ?? '',
        notificationCategory:
            (json['notification_category'] as String?) ?? '',
        data: json['data'] is Map<String, dynamic>
            ? NotificationData.fromJson(
                json['data'] as Map<String, dynamic>)
            : NotificationData(message: ''),
        isRead: (json['is_read'] as bool?) ?? false,
        createdAt:
            DateTime.tryParse((json['created_at'] as String?) ?? '') ??
                DateTime.now(),
      );

  NotificationModel copyWith({bool? isRead}) => NotificationModel(
        id: id,
        notificationType: notificationType,
        notificationTypeDisplay: notificationTypeDisplay,
        notificationCategory: notificationCategory,
        data: data,
        isRead: isRead ?? this.isRead,
        createdAt: createdAt,
      );
}
