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
///   4. LocalErrors constant keyed on DioExceptionType (never raw e.message)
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

      final title = data['title'];
      final titleStr = title is String && title.isNotEmpty ? title : null;

      // 2. Extract a specific message from detail (plain string or Python repr).
      final detail = data['detail'];
      String? detailMsg;
      if (detail is String) {
        detailMsg = _looksLikePythonRepr(detail)
            ? _extractFromPythonRepr(detail)
            : detail;
      }

      // 3. Combine title + detail when both available; otherwise whichever exists.
      if (titleStr != null && detailMsg != null) return '$titleStr: $detailMsg';
      if (detailMsg != null) return detailMsg;
      if (titleStr != null) return titleStr;
    }

    // 4. Map Dio transport errors to safe, user-friendly messages.
    //    Never return e.message here — it contains internal hostnames.
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return LocalErrors.connectionTimeout;
      case DioExceptionType.connectionError:
      case DioExceptionType.unknown:
        return LocalErrors.noInternet;
      case DioExceptionType.badCertificate:
        return LocalErrors.serverUnreachable;
      default:
        return LocalErrors.unexpected;
    }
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

  // Extracts the first human-readable string from a Python ErrorDetail repr.
  // e.g. "{'non_field_errors': [ErrorDetail(string='Start date cannot be in the future.', code='invalid')]}"
  // → "Start date cannot be in the future."
  static String? _extractFromPythonRepr(String s) {
    final match = RegExp(r'ErrorDetail\(string="([^"]+)"').firstMatch(s) ??
        RegExp(r"ErrorDetail\(string='([^']+)'").firstMatch(s);
    return match?.group(1);
  }
}
