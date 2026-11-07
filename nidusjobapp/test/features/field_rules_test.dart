import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/features/profile/provider/field_rules_provider.dart';

void main() {
  final rules = FieldRules.fromJson({
    'profile_type': 'job_seeker',
    'groups': [
      {
        'key': 'personal',
        'label': 'Personal',
        'fields': [
          {'field_name': 'phone_number', 'label': 'Phone', 'is_required': true},
          {'field_name': 'city', 'label': 'City', 'is_required': false},
        ],
      },
      {
        'key': 'education',
        'label': 'Education',
        'fields': [
          {'field_name': 'education.grade', 'is_required': true},
          // Identity fields are enforced whatever the admin toggle says.
          {'field_name': 'education.institution_name', 'is_required': false,
           'is_identity': true},
        ],
      },
    ],
  });

  test('required + identity fields are required; others are not', () {
    expect(rules.isRequired('phone_number'), isTrue);
    expect(rules.isRequired('education.grade'), isTrue);
    expect(rules.isRequired('education.institution_name'), isTrue);
    expect(rules.isRequired('city'), isFalse);
  });

  test('label adds a star only when required (or always)', () {
    expect(rules.label('phone_number', 'Phone'), 'Phone *');
    expect(rules.label('city', 'City'), 'City');
    expect(rules.label('city', 'City', always: true), 'City *');
  });

  test('missing lists only required + empty fields', () {
    expect(
      rules.missing({
        'phone_number': ('Phone', true),
        'education.grade': ('Grade', false),
        'city': ('City', true),
      }),
      ['Phone'],
    );
  });

  test('none never requires anything', () {
    expect(FieldRules.none.isRequired('phone_number'), isFalse);
    expect(FieldRules.none.missing({'phone_number': ('Phone', true)}), isEmpty);
  });
}
