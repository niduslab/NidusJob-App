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
      // 1. Specific field errors — most informative. Some endpoints only
      //    fill the `_legacy` wrapper, so look there too.
      final legacy = data['_legacy'];
      for (final errors in [
        data['errors'],
        if (legacy is Map) legacy['errors'],
        if (legacy is Map) legacy['error'],
      ]) {
        final msg = _firstFieldMessage(errors);
        if (msg != null) return msg;
      }

      final title = data['title'];
      final titleStr = title is String && title.isNotEmpty ? title : null;

      // 2. Extract a specific message from detail (plain string or Python repr).
      final detail = data['detail'];
      String? detailMsg;
      if (detail is String) {
        if (_looksLikePythonRepr(detail)) {
          // A field validation error the backend wrapped in a generic title
          // (e.g. 500 "Internal Server Error"). The field message alone is
          // what the user needs — the title would only confuse them.
          final extracted = _extractFromPythonRepr(detail);
          if (extracted != null) return extracted;
        } else {
          detailMsg = detail;
        }
      }

      // 5xx with a plain detail is an internal exception (DB errors, stack
      // text, user emails) — never show it to the user.
      if ((e.response?.statusCode ?? 0) >= 500) return LocalErrors.serverError;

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

  // First human-readable message in a field-errors map. Values may be a list
  // of strings, a plain string, or a nested map (e.g. {"details": {...}}).
  // Wrapper keys whose string values are generic, not a field's message.
  static const _metaKeys = {
    'type', 'code', 'title', 'message', 'detail', 'details', 'error', 'status',
  };

  static String? _firstFieldMessage(Object? errors, [int depth = 0]) {
    if (errors is! Map || depth > 2) return null;
    for (final entry in errors.entries) {
      if (_isSentinelCode(entry.key)) continue;
      final v = entry.value;
      if (v is List && v.isNotEmpty && v.first is String) return v.first as String;
      if (v is String && v.isNotEmpty && !_metaKeys.contains(entry.key)) {
        return v;
      }
      final nested = _firstFieldMessage(v, depth + 1);
      if (nested != null) return nested;
    }
    return null;
  }

  /// The first value the error body carries under [key] — top level,
  /// `errors`, `details` or `_legacy.errors` (lists give their first item).
  /// e.g. `value(e, 'reactivation_token')`.
  static String? value(DioException e, String key) {
    final data = e.response?.data;
    if (data is! Map) return null;
    final legacy = data['_legacy'];
    for (final source in [
      data,
      data['errors'],
      data['details'],
      if (legacy is Map) legacy['errors'],
      if (legacy is Map) legacy,
    ]) {
      if (source is! Map || !source.containsKey(key)) continue;
      var v = source[key];
      if (v is List) v = v.isEmpty ? null : v.first;
      if (v == null) continue;
      final s = '$v'.trim();
      if (s.isNotEmpty) return s;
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
