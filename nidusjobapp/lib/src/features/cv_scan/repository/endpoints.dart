class CvScanEndpoints {
  CvScanEndpoints._();

  /// Parse-only CV endpoint (returns structured JSON, persists nothing,
  /// repeatable — not the once-per-account one-click variant).
  /// Relative path — Dio's baseUrl already points at the API root.
  static const parseCv = '/ai/cv-parser/parse/';
}
