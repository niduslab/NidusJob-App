const Object _notifSentinel = Object();

/// One notification type the user can switch off, as the server lists it
/// for the user's role (`available_notification_types`: `{value, label}`).
class NotificationTypeOption {
  final String value;
  final String label;

  const NotificationTypeOption({required this.value, required this.label});
}

class NotificationPreferencesModel {
  final int id;
  final bool receiveEmailNotifications;
  final bool receivePushNotifications;
  final bool quietHoursEnabled;
  final String? quietHoursStart;
  final String? quietHoursEnd;
  final List<String> disallowedNotificationTypes;

  /// Types that fit this user's role, from the server (same list the web
  /// shows). Empty when the server didn't send it — the view then falls
  /// back to its own job-seeker list.
  final List<NotificationTypeOption> availableTypes;

  const NotificationPreferencesModel({
    required this.id,
    required this.receiveEmailNotifications,
    required this.receivePushNotifications,
    required this.quietHoursEnabled,
    this.quietHoursStart,
    this.quietHoursEnd,
    this.disallowedNotificationTypes = const [],
    this.availableTypes = const [],
  });

  /// Parses `available_notification_types`: a list of `{value, label}`
  /// (or plain type strings). Anything unexpected is skipped.
  static List<NotificationTypeOption> parseAvailable(Object? raw) {
    if (raw is! List) return const [];
    final out = <NotificationTypeOption>[];
    for (final e in raw) {
      if (e is Map) {
        final value = e['value']?.toString() ?? '';
        if (value.isEmpty) continue;
        final label = e['label']?.toString() ?? '';
        out.add(NotificationTypeOption(
            value: value, label: label.isEmpty ? value : label));
      } else if (e is String && e.isNotEmpty) {
        out.add(NotificationTypeOption(value: e, label: e));
      }
    }
    return out;
  }

  bool isTypeEnabled(String type) =>
      !disallowedNotificationTypes.contains(type);

  factory NotificationPreferencesModel.fromJson(
    Map<String, dynamic> json, {
    List<NotificationTypeOption> availableTypes = const [],
  }) =>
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
        availableTypes: availableTypes,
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
        availableTypes: availableTypes,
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
