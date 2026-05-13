import 'package:dio/dio.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';

/// Centralised parser for backend RFC-7807-style error responses.
///
/// Expected backend shape:
/// {
///   "title":  "Validation Failed",
///   "detail": "...(may be a raw Python repr — not safe for display)...",
///   "errors": {
///     "email": ["No account found with this email address."],
///     "EMAIL_NOT_VERIFIED": []          ← sentinel code, not a field
///   }
/// }
///
/// Message priority:
///   1. First human-readable entry in errors map (skips sentinel codes)
///   2. title field
///   3. detail field (only when it doesn't look like a Python repr)
///   4. DioException.message (timeout, DNS failure, etc.)
///   5. LocalErrors.unexpected
class ApiError {
  const ApiError._();

  static String message(DioException e) {
    final data = e.response?.data;
    if (data is Map<String, dynamic>) {
      // 1. Specific field errors — most informative.
      final errors = data['errors'];
      if (errors is Map) {
        for (final entry in (errors as Map<String, dynamic>).entries) {
          if (_isSentinelCode(entry.key)) continue;
          final list = entry.value;
          if (list is List && list.isNotEmpty) {
            return list.first.toString();
          }
        }
      }

      // 2. Title — clean, always human-readable.
      final title = data['title'];
      if (title is String && title.isNotEmpty) return title;

      // 3. Detail — only when it is a plain string, not a Python repr.
      final detail = data['detail'];
      if (detail is String && !_looksLikePythonRepr(detail)) return detail;
    }

    // 4. Dio transport-level message (timeout, no route to host, etc.).
    final dioMsg = e.message;
    if (dioMsg != null && dioMsg.isNotEmpty) return dioMsg;

    return LocalErrors.unexpected;
  }

  /// Returns the first sentinel code found in the errors map
  /// (e.g. 'EMAIL_NOT_VERIFIED'), or null for ordinary responses.
  static String? code(DioException e) {
    final data = e.response?.data;
    if (data is Map<String, dynamic>) {
      final errors = data['errors'];
      if (errors is Map) {
        for (final key in (errors as Map<String, dynamic>).keys) {
          if (_isSentinelCode(key)) return key;
        }
      }
    }
    return null;
  }

  // Sentinel codes are ALL_CAPS_WITH_UNDERSCORES (e.g. EMAIL_NOT_VERIFIED).
  // Regular field names from Django are always lowercase snake_case.
  static bool _isSentinelCode(Object? key) {
    if (key is! String) return false;
    return key == key.toUpperCase() && key.contains('_');
  }

  // Python ErrorDetail reprs look like "{'field': [ErrorDetail(...)]}".
  static bool _looksLikePythonRepr(String s) =>
      s.startsWith('{') || s.contains('ErrorDetail(');
}
