import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/profile/repository/endpoints.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/utils/talker.dart';

/// Admin-configured mandatory profile fields
/// (GET /auth/profile/jobseeker/field-requirements/), same source as the web
/// `useJobSeekerFieldRules`. Keys are BACKEND field names: personal ones like
/// `phone_number`, section ones like `education.degree`.
class FieldRules {
  final Set<String> _required;

  const FieldRules(this._required);

  /// Empty rules — used while loading or if the request fails; forms then
  /// fall back to their built-in required fields and the server still
  /// validates on save.
  static const none = FieldRules({});

  factory FieldRules.fromJson(Map<String, dynamic> json) {
    final required = <String>{};
    for (final g in json['groups'] as List<dynamic>? ?? const []) {
      for (final f in (g as Map<String, dynamic>)['fields']
              as List<dynamic>? ??
          const []) {
        final m = f as Map<String, dynamic>;
        // Identity fields (a certificate's name, a job's title…) are enforced
        // on every entry whatever the admin toggle says.
        if (m['is_required'] == true || m['is_identity'] == true) {
          required.add(m['field_name'] as String? ?? '');
        }
      }
    }
    return FieldRules(required);
  }

  bool isRequired(String key) => _required.contains(key);

  /// "Degree *" when required. [always] keeps a form's built-in rule.
  String label(String key, String text, {bool always = false}) =>
      always || isRequired(key) ? '$text *' : text;

  /// Labels of required fields that are empty, from {key: (label, isEmpty)}.
  List<String> missing(Map<String, (String, bool)> fields) => [
        for (final e in fields.entries)
          if (isRequired(e.key) && e.value.$2) e.value.$1,
      ];
}

final fieldRulesProvider = FutureProvider<FieldRules>((ref) async {
  try {
    final resp =
        await ref.read(dioProvider).get(ProfileEndpoints.fieldRequirements);
    final body = resp.data as Map<String, dynamic>;
    final data = body['data'] is Map<String, dynamic>
        ? body['data'] as Map<String, dynamic>
        : body;
    return FieldRules.fromJson(data);
  } catch (e, st) {
    talker.handle(e, st, 'Field requirements unavailable');
    return FieldRules.none;
  }
});
