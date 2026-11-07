import 'package:flutter/material.dart';

// ATS report stored on each resume as `ats_scores`, produced by
// POST /auth/profile/resumes/ats-check/. Mirrors web `AtsReport`.

double _d(Object? v) =>
    v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '') ?? 0;

String _s(Object? v) => v is String ? v : '';

List<String> _list(Object? v) =>
    (v as List<dynamic>? ?? const []).map((e) => e.toString()).toList();

/// Grade bands — same as the backend scorer (ats_checker.GRADES) and web.
({String label, Color color, Color soft, String summary}) atsGrade(
    double score) {
  if (score >= 85) {
    return (
      label: 'Excellent',
      color: const Color(0xFF15803D),
      soft: const Color(0xFFDCFCE7),
      summary: 'Applicant tracking systems will read this resume cleanly '
          'and it shows strong, measurable results.',
    );
  }
  if (score >= 70) {
    return (
      label: 'Good',
      color: const Color(0xFF0F766E),
      soft: const Color(0xFFCCFBF1),
      summary: 'Most ATS will read this resume correctly. A few fixes below '
          'can push it into Excellent.',
    );
  }
  if (score >= 55) {
    return (
      label: 'Fair',
      color: const Color(0xFFB45309),
      soft: const Color(0xFFFEF3C7),
      summary: 'An ATS can read it, but gaps in structure or content will '
          'cost you rankings. Start with the top fixes.',
    );
  }
  if (score >= 40) {
    return (
      label: 'Needs work',
      color: const Color(0xFFC2410C),
      soft: const Color(0xFFFFEDD5),
      summary: 'Important information is missing or hard for an ATS to '
          'find. The fixes below matter a lot.',
    );
  }
  return (
    label: 'Poor',
    color: const Color(0xFFB91C1C),
    soft: const Color(0xFFFEE2E2),
    summary:
        'Most ATS will struggle with this resume. Fix the critical issues first.',
  );
}

/// Colour for a part score (category / check) by how much of max it earned.
Color atsRatioColor(double score, double max) {
  final r = max > 0 ? score / max : 0;
  if (r >= 0.85) return const Color(0xFF16A34A);
  if (r >= 0.6) return const Color(0xFF0D9488);
  if (r >= 0.35) return const Color(0xFFD97706);
  return const Color(0xFFDC2626);
}

class AtsCategory {
  final String key;
  final String label;
  final String description;
  final double score;
  final double maxScore;

  const AtsCategory({
    required this.key,
    required this.label,
    required this.description,
    required this.score,
    required this.maxScore,
  });

  factory AtsCategory.fromJson(Map<String, dynamic> j) => AtsCategory(
        key: _s(j['key']),
        label: _s(j['label']),
        description: _s(j['description']),
        score: _d(j['score']),
        maxScore: _d(j['max_score']),
      );
}

class AtsCheck {
  final String label;
  final String category;
  final double score;
  final double maxScore;
  final bool passed;
  final String message;
  final String tip;
  final String severity; // critical | warning | info

  const AtsCheck({
    required this.label,
    required this.category,
    required this.score,
    required this.maxScore,
    required this.passed,
    required this.message,
    required this.tip,
    required this.severity,
  });

  factory AtsCheck.fromJson(Map<String, dynamic> j) => AtsCheck(
        label: _s(j['label']).isNotEmpty ? _s(j['label']) : _s(j['name']),
        category: _s(j['category']),
        score: _d(j['score']),
        maxScore: _d(j['max_score']),
        passed: j['passed'] as bool? ?? false,
        message: _s(j['message']),
        tip: _s(j['tip']),
        severity: _s(j['severity']).isNotEmpty ? _s(j['severity']) : 'info',
      );

  double get lost => maxScore - score;
}

class AtsReport {
  final int version;
  final String status;
  final DateTime? analyzedAt;
  final double? totalScore;
  final List<AtsCategory> categories;
  final List<AtsCheck> checks;
  final List<String> highlights;
  final List<String> capsApplied;
  final Map<String, dynamic> stats;
  final List<String> skills;
  final List<String> skillsBacked;

  const AtsReport({
    required this.version,
    required this.status,
    this.analyzedAt,
    this.totalScore,
    required this.categories,
    required this.checks,
    required this.highlights,
    required this.capsApplied,
    required this.stats,
    required this.skills,
    required this.skillsBacked,
  });

  /// Null when `ats_scores` is empty (never scored).
  static AtsReport? fromJson(Object? raw) {
    if (raw is! Map<String, dynamic> || raw.isEmpty) return null;
    final kw = raw['keyword_analysis'];
    return AtsReport(
      version: (raw['version'] as num?)?.toInt() ?? 0,
      status: _s(raw['status']),
      analyzedAt: DateTime.tryParse(_s(raw['analyzed_at']))?.toLocal(),
      totalScore: raw['total_score'] == null
          ? (raw['percentage'] == null ? null : _d(raw['percentage']))
          : _d(raw['total_score']),
      categories: (raw['categories'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>()
          .map(AtsCategory.fromJson)
          .toList(),
      checks: (raw['checks'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>()
          .map(AtsCheck.fromJson)
          .toList(),
      highlights: _list(raw['highlights']),
      capsApplied: _list(raw['caps_applied']),
      stats: raw['stats'] is Map<String, dynamic>
          ? raw['stats'] as Map<String, dynamic>
          : const {},
      skills: kw is Map ? _list(kw['skills']) : const [],
      skillsBacked: kw is Map ? _list(kw['skills_backed']) : const [],
    );
  }

  /// Checks that lost points and have a tip — biggest loss first, then
  /// critical before warning before info. Same order as the web.
  List<AtsCheck> get topFixes {
    const sev = {'critical': 0, 'warning': 1, 'info': 2};
    return checks.where((c) => c.tip.isNotEmpty && c.score < c.maxScore).toList()
      ..sort((a, b) {
        final byLoss = b.lost.compareTo(a.lost);
        return byLoss != 0
            ? byLoss
            : (sev[a.severity] ?? 2).compareTo(sev[b.severity] ?? 2);
      });
  }
}
