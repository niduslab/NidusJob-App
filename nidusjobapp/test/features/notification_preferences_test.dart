import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/features/notifications/model/notification_preferences_model.dart';

void main() {
  group('available_notification_types', () {
    test('parses {value, label} pairs and skips junk', () {
      final types = NotificationPreferencesModel.parseAvailable([
        {'value': 'application_status_update', 'label': 'Application Status Update'},
        {'value': 'recommended_job'},
        {'label': 'no value'},
        'profile_viewed',
        42,
      ]);
      expect(types.map((t) => t.value),
          ['application_status_update', 'recommended_job', 'profile_viewed']);
      expect(types.first.label, 'Application Status Update');
      expect(types[1].label, 'recommended_job'); // falls back to the value
    });

    test('missing or wrong shape → empty (view uses its fallback list)', () {
      expect(NotificationPreferencesModel.parseAvailable(null), isEmpty);
      expect(NotificationPreferencesModel.parseAvailable({'a': 1}), isEmpty);
    });

    test('kept through copyWith/toggleType, never sent back to the server', () {
      final prefs = NotificationPreferencesModel.fromJson(
        {
          'id': 1,
          'receive_email_notifications': true,
          'disallowed_notification_types': ['profile_viewed'],
        },
        availableTypes: const [
          NotificationTypeOption(value: 'profile_viewed', label: 'Profile Views'),
        ],
      );
      final toggled = prefs.toggleType('profile_viewed');
      expect(toggled.isTypeEnabled('profile_viewed'), isTrue);
      expect(toggled.availableTypes.single.value, 'profile_viewed');
      expect(toggled.toJson().containsKey('available_notification_types'),
          isFalse);
    });
  });
}
