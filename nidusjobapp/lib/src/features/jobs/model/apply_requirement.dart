import 'package:dio/dio.dart';

/// A profile field still missing before the user may apply.
class ApplyMissingField {
  final String fieldName;
  final String label;
  final String group;

  const ApplyMissingField({
    required this.fieldName,
    required this.label,
    required this.group,
  });

  factory ApplyMissingField.fromJson(Map<String, dynamic> json) =>
      ApplyMissingField(
        fieldName: json['field_name']?.toString() ?? '',
        label: json['label']?.toString() ?? '',
        group: json['group']?.toString() ?? '',
      );
}

/// Can the job seeker apply yet? The same gate the apply endpoint enforces:
/// the profile must be at least [minimumPercent] complete (set by admins).
class ApplyRequirement {
  final int minimumPercent;
  final int profilePercent;
  final bool canApply;
  final List<ApplyMissingField> missingFields;

  /// The server's own sentence, when it refused an apply.
  final String? message;

  const ApplyRequirement({
    required this.minimumPercent,
    required this.profilePercent,
    required this.canApply,
    this.missingFields = const [],
    this.message,
  });

  /// `GET /auth/profile/jobseeker/apply-requirement/` → `data`.
  factory ApplyRequirement.fromJson(Map<String, dynamic> json) =>
      ApplyRequirement(
        minimumPercent: _int(json['minimum_percent']),
        profilePercent: _int(json['profile_percent']),
        // Missing flag = don't block (the apply endpoint still checks).
        canApply: json['can_apply'] != false,
        missingFields: _fields(json['missing_fields']),
      );

  /// The apply endpoint's `profile_incomplete` refusal, or null for any
  /// other failure. The error middleware nests the body under `_legacy`.
  static ApplyRequirement? fromRefusal(DioException e) {
    final data = e.response?.data;
    if (data is! Map) return null;
    final legacy = data['_legacy'];
    final body = legacy is Map ? legacy : data;
    if (body['code'] != 'profile_incomplete') return null;
    final error = body['error'];
    return ApplyRequirement(
      minimumPercent: _int(body['minimum_percent']),
      profilePercent: _int(body['profile_completion']),
      canApply: false,
      missingFields: _fields(body['missing_fields']),
      message: error is String && error.isNotEmpty ? error : null,
    );
  }

  /// "Your profile is 62% complete. You need at least 80% to apply."
  String get summary =>
      message ??
      'Your profile is $profilePercent% complete. '
          'You need at least $minimumPercent% to apply.';

  static int _int(Object? v) =>
      v is num ? v.round() : (num.tryParse(v?.toString() ?? '')?.round() ?? 0);

  static List<ApplyMissingField> _fields(Object? v) => v is List
      ? v
          .whereType<Map>()
          .map((m) => ApplyMissingField.fromJson(m.cast<String, dynamic>()))
          .where((f) => f.label.isNotEmpty)
          .toList()
      : const [];
}
