// GET /jobs/applications/{id}/tracker/ — Live Application Tracker
// (plan-gated by `anti_ghosting_tracker_enabled`).

DateTime? _date(Object? v) =>
    v is String ? DateTime.tryParse(v)?.toLocal() : null;

String _str(Object? v) => v is String ? v : '';

int _int(Object? v) =>
    v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? 0;

/// Django DecimalFields arrive as strings ("75.00"), so accept both.
double? _num(Object? v) =>
    v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '');

Map<String, dynamic> _map(Object? v) =>
    v is Map<String, dynamic> ? v : const {};

String rankBucketLabel(String bucket) => switch (bucket) {
      'top_10' => 'Top 10%',
      'top_25' => 'Top 25%',
      'top_50' => 'Top 50%',
      'in_pool' => 'In the candidate pool',
      _ => '',
    };

class TrackerStage {
  final String key;
  final String label;
  final bool reached;
  final DateTime? reachedAt;
  final String rankBucket;

  const TrackerStage({
    required this.key,
    required this.label,
    required this.reached,
    this.reachedAt,
    required this.rankBucket,
  });

  factory TrackerStage.fromJson(Map<String, dynamic> json) => TrackerStage(
        key: _str(json['key']),
        label: _str(json['label']),
        reached: json['reached'] as bool? ?? false,
        reachedAt: _date(json['reached_at']),
        rankBucket: _str(json['rank_bucket']),
      );
}

class TrackerStatusChange {
  final String status;
  final DateTime? changedAt;

  const TrackerStatusChange({required this.status, this.changedAt});

  factory TrackerStatusChange.fromJson(Map<String, dynamic> json) =>
      TrackerStatusChange(
        status: _str(json['status']),
        changedAt: _date(json['changed_at']),
      );
}

class EngagementBucket {
  final int count;
  final DateTime? lastViewedAt;
  final List<DateTime> history;

  const EngagementBucket({
    required this.count,
    this.lastViewedAt,
    required this.history,
  });

  factory EngagementBucket.fromJson(Map<String, dynamic> json) =>
      EngagementBucket(
        count: _int(json['count']),
        lastViewedAt: _date(json['last_viewed_at']),
        history: (json['history'] as List<dynamic>? ?? const [])
            .map(_date)
            .whereType<DateTime>()
            .toList(),
      );

  bool get viewedToday =>
      lastViewedAt != null &&
      DateTime.now().difference(lastViewedAt!) < const Duration(hours: 24);
}

class AiEvaluation {
  final bool available;
  final double? yourScore;
  final double? highest;
  final double? lowest;
  final double? average;
  final int scoredCandidates;
  /// 'top_candidate' | 'bulk_hiring' — which employer tool ran the AI.
  final String source;

  const AiEvaluation({
    required this.available,
    this.yourScore,
    this.highest,
    this.lowest,
    this.average,
    required this.scoredCandidates,
    this.source = '',
  });

  factory AiEvaluation.fromJson(Map<String, dynamic> json) => AiEvaluation(
        available: json['available'] as bool? ?? false,
        yourScore: _num(json['your_score']),
        highest: _num(json['highest']),
        lowest: _num(json['lowest']),
        average: _num(json['average']),
        scoredCandidates: _int(json['scored_candidates']),
        source: _str(json['source']),
      );

  String get sourceLabel => source == 'bulk_hiring'
      ? 'Bulk Hiring Automation'
      : 'Top Candidate Analysis';
}

class JobHealth {
  final int totalApplicants;
  final DateTime? hrLastActiveAt;
  final int? daysUntilDeadline;
  final bool isClosed;
  final bool isEmployerSleeping;

  const JobHealth({
    required this.totalApplicants,
    this.hrLastActiveAt,
    this.daysUntilDeadline,
    required this.isClosed,
    required this.isEmployerSleeping,
  });

  factory JobHealth.fromJson(Map<String, dynamic> json) => JobHealth(
        totalApplicants: _int(json['total_applicants']),
        hrLastActiveAt: _date(json['hr_last_active_at']),
        daysUntilDeadline: _num(json['days_until_deadline'])?.toInt(),
        isClosed: json['is_closed'] as bool? ?? false,
        isEmployerSleeping: json['is_employer_sleeping'] as bool? ?? false,
      );
}

class ApplicationTrackerModel {
  final String status;
  final String rankBucket;
  final List<TrackerStage> timeline;
  final List<TrackerStatusChange> statusLog;
  final EngagementBucket profileViews;
  final EngagementBucket resumeViews;
  final EngagementBucket coverLetterViews;
  /// Applicant counts per pipeline stage, in display order.
  final List<({String label, int count})> pipeline;
  final AiEvaluation ai;
  final JobHealth jobHealth;

  const ApplicationTrackerModel({
    required this.status,
    required this.rankBucket,
    required this.timeline,
    required this.statusLog,
    required this.profileViews,
    required this.resumeViews,
    required this.coverLetterViews,
    required this.pipeline,
    required this.ai,
    required this.jobHealth,
  });

  factory ApplicationTrackerModel.fromJson(Map<String, dynamic> json) {
    final engagement = _map(json['engagement']);
    final p = _map(json['pipeline']);
    return ApplicationTrackerModel(
      status: _str(json['application_status']),
      rankBucket: _str(json['rank_bucket']),
      timeline: (json['timeline'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>()
          .map(TrackerStage.fromJson)
          .toList(),
      statusLog: (json['status_log'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>()
          .map(TrackerStatusChange.fromJson)
          .toList(),
      profileViews: EngagementBucket.fromJson(_map(engagement['profile'])),
      // Older backends only sent the top-level `resume_views`.
      resumeViews: EngagementBucket.fromJson(
          _map(engagement['resume'] ?? json['resume_views'])),
      coverLetterViews:
          EngagementBucket.fromJson(_map(engagement['cover_letter'])),
      pipeline: [
        (label: 'Submitted', count: _int(p['submitted'])),
        (label: 'Under review', count: _int(p['under_review'])),
        (label: 'Shortlisted', count: _int(p['shortlisted'])),
        (label: 'Interview', count: _int(p['interview'])),
        (label: 'Silver', count: _int(p['silver_candidate'])),
        (label: 'Hired', count: _int(p['hired'])),
        (label: 'Rejected', count: _int(p['rejected'])),
      ],
      ai: AiEvaluation.fromJson(_map(json['ai_evaluation'])),
      jobHealth: JobHealth.fromJson(_map(json['job_health'])),
    );
  }

  /// Index of the first stage not yet reached (the "current" step), or -1.
  int get currentStageIndex => timeline.indexWhere((s) => !s.reached);
}
