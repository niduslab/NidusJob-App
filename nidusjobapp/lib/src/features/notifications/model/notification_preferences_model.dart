const Object _notifSentinel = Object();

class NotificationPreferencesModel {
  final int id;
  final bool receiveEmailNotifications;
  final bool receivePushNotifications;
  final bool quietHoursEnabled;
  final String? quietHoursStart;
  final String? quietHoursEnd;
  final List<String> disallowedNotificationTypes;

  const NotificationPreferencesModel({
    required this.id,
    required this.receiveEmailNotifications,
    required this.receivePushNotifications,
    required this.quietHoursEnabled,
    this.quietHoursStart,
    this.quietHoursEnd,
    this.disallowedNotificationTypes = const [],
  });

  bool isTypeEnabled(String type) =>
      !disallowedNotificationTypes.contains(type);

  factory NotificationPreferencesModel.fromJson(Map<String, dynamic> json) =>
      NotificationPreferencesModel(
        id: (json['id'] as int?) ?? 0,
        receiveEmailNotifications:
            json['receive_email_notifications'] as bool? ?? true,
        receivePushNotifications:
            json['receive_push_notifications'] as bool? ?? true,
        quietHoursEnabled: json['quiet_hours_enabled'] as bool? ?? false,
        quietHoursStart: json['quiet_hours_start'] as String?,
        quietHoursEnd: json['quiet_hours_end'] as String?,
        disallowedNotificationTypes:
            (json['disallowed_notification_types'] as List<dynamic>?)
                    ?.map((e) => e as String)
                    .toList() ??
                [],
      );

  Map<String, dynamic> toJson() => {
        'receive_email_notifications': receiveEmailNotifications,
        'receive_push_notifications': receivePushNotifications,
        'quiet_hours_enabled': quietHoursEnabled,
        'quiet_hours_start': quietHoursStart,
        'quiet_hours_end': quietHoursEnd,
        'disallowed_notification_types': disallowedNotificationTypes,
      };

  NotificationPreferencesModel copyWith({
    bool? receiveEmailNotifications,
    bool? receivePushNotifications,
    bool? quietHoursEnabled,
    Object? quietHoursStart = _notifSentinel,
    Object? quietHoursEnd = _notifSentinel,
    List<String>? disallowedNotificationTypes,
  }) =>
      NotificationPreferencesModel(
        id: id,
        receiveEmailNotifications:
            receiveEmailNotifications ?? this.receiveEmailNotifications,
        receivePushNotifications:
            receivePushNotifications ?? this.receivePushNotifications,
        quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
        quietHoursStart: identical(quietHoursStart, _notifSentinel)
            ? this.quietHoursStart
            : quietHoursStart as String?,
        quietHoursEnd: identical(quietHoursEnd, _notifSentinel)
            ? this.quietHoursEnd
            : quietHoursEnd as String?,
        disallowedNotificationTypes:
            disallowedNotificationTypes ?? this.disallowedNotificationTypes,
      );

  NotificationPreferencesModel toggleType(String type) {
    final updated = List<String>.from(disallowedNotificationTypes);
    if (updated.contains(type)) {
      updated.remove(type);
    } else {
      updated.add(type);
    }
    return copyWith(disallowedNotificationTypes: updated);
  }
}
