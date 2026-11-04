/// Small shared input validators + a free-text date normalizer.
///
/// These were previously inlined per screen. Extracted here because the CV-scan
/// import flow needs to validate OCR-extracted vital fields (email/phone) and
/// coerce the parser's free-text dates into the `YYYY-MM-DD` the backend needs.
class Validators {
  const Validators._();

  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static bool isValidEmail(String? value) {
    final v = value?.trim() ?? '';
    return v.isNotEmpty && _email.hasMatch(v);
  }

  /// Loose phone check: at least 7 digits after stripping formatting.
  static bool isValidPhone(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    return digits.length >= 7 && digits.length <= 15;
  }

  static bool isNotBlank(String? value) => (value?.trim() ?? '').isNotEmpty;

  /// Matches the backend's Django `URLField` expectation: needs an http(s)
  /// scheme and a host, or it rejects with "Enter a valid URL."
  static bool isValidUrl(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return false;
    final uri = Uri.tryParse(v);
    if (uri == null) return false;
    return (uri.scheme == 'http' || uri.scheme == 'https') && uri.host.isNotEmpty;
  }
}

/// Coerces a free-text date (as returned by the CV parser) into `YYYY-MM-DD`.
///
/// Returns `null` when nothing date-like can be found — callers should then
/// drop the value rather than send garbage the backend rejects.
///
/// Handles: `2020`, `2020-05`, `2020-05-15`, `05/2020`, `2020/05/15`,
/// `Jan 2020`, `January 2020`, `May 15, 2020`.
class DateNormalizer {
  const DateNormalizer._();

  static const _months = {
    'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6,
    'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
  };

  static String? toIso(String? raw) {
    final text = (raw ?? '').trim().toLowerCase();
    if (text.isEmpty) return null;
    if (text.contains('present') || text.contains('current') || text.contains('now')) {
      return null;
    }

    // ISO-ish: 2020-05-15 / 2020/05/15 / 2020-05 / 2020
    final iso = RegExp(r'(\d{4})[-/](\d{1,2})(?:[-/](\d{1,2}))?').firstMatch(text);
    if (iso != null) {
      final y = iso.group(1)!;
      final m = int.parse(iso.group(2)!);
      final d = iso.group(3) != null ? int.parse(iso.group(3)!) : 1;
      return _fmt(y, m, d);
    }

    // Month name + year: "jan 2020", "january 2020", "may 15, 2020"
    final monthMatch = RegExp(r'([a-z]{3,})\.?\s*(\d{1,2})?,?\s*(\d{4})').firstMatch(text);
    if (monthMatch != null) {
      final mKey = monthMatch.group(1)!.substring(0, 3);
      final month = _months[mKey];
      if (month != null) {
        final d = monthMatch.group(2) != null ? int.parse(monthMatch.group(2)!) : 1;
        final y = monthMatch.group(3)!;
        return _fmt(y, month, d);
      }
    }

    // Bare year
    final year = RegExp(r'\b(19|20)\d{2}\b').firstMatch(text);
    if (year != null) return '${year.group(0)}-01-01';

    return null;
  }

  static String? _fmt(String year, int month, int day) {
    if (month < 1 || month > 12) return null;
    if (day < 1 || day > 31) day = 1;
    final mm = month.toString().padLeft(2, '0');
    final dd = day.toString().padLeft(2, '0');
    return '$year-$mm-$dd';
  }
}
