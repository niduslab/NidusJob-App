// GET /dashboard/jobseeker/insights/ — Home "insights" cards (web 2026-10-31).

int _int(Object? v) =>
    v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? 0;

/// Null stays null — the backend sends null for stages the plan hides.
int? _intOrNull(Object? v) =>
    v == null ? null : (v is num ? v.toInt() : int.tryParse(v.toString()));

String _str(Object? v) => v is String ? v : '';

Map<String, dynamic> _map(Object? v) =>
    v is Map<String, dynamic> ? v : const {};

class PipelineStages {
  final int awaiting;
  final int? viewed; // null = hidden by plan
  final int? shortlisted; // null = hidden by plan
  final int interview;
  final int offer;
  final int keptOnFile;
  final int rejected;
  final int withdrawn;

  const PipelineStages({
    required this.awaiting,
    this.viewed,
    this.shortlisted,
    required this.interview,
    required this.offer,
    required this.keptOnFile,
    required this.rejected,
    required this.withdrawn,
  });

  factory PipelineStages.fromJson(Map<String, dynamic> j) => PipelineStages(
        awaiting: _int(j['awaiting']),
        viewed: _intOrNull(j['viewed']),
        shortlisted: _intOrNull(j['shortlisted']),
        interview: _int(j['interview']),
        offer: _int(j['offer']),
        keptOnFile: _int(j['kept_on_file']),
        rejected: _int(j['rejected']),
        withdrawn: _int(j['withdrawn']),
      );
}

class ClosingSoonJob {
  final int jobId;
  final String title;
  final String company;
  final int hoursLeft;

  const ClosingSoonJob({
    required this.jobId,
    required this.title,
    required this.company,
    required this.hoursLeft,
  });

  factory ClosingSoonJob.fromJson(Map<String, dynamic> j) => ClosingSoonJob(
        jobId: _int(j['job_id']),
        title: _str(j['job_title']),
        company: _str(j['company_name']),
        hoursLeft: _int(j['hours_left']),
      );

  /// Same wording as web NextStepsCard.timeLeft.
  ({String text, bool urgent}) get timeLeft {
    if (hoursLeft < 1) return (text: 'Closes within the hour', urgent: true);
    if (hoursLeft < 24) return (text: '${hoursLeft}h left', urgent: true);
    final days = hoursLeft ~/ 24;
    return (text: '$days day${days == 1 ? '' : 's'} left', urgent: false);
  }
}

class PrimaryResumeInfo {
  final String name;
  final int? atsScore; // only when the report is current
  final String atsStatus;

  const PrimaryResumeInfo({
    required this.name,
    this.atsScore,
    required this.atsStatus,
  });
}

class DashboardInsightsModel {
  final int pipelineTotal;
  final PipelineStages stages;
  final int responded;
  final int? responseRate; // null with no applications
  final List<({DateTime weekStart, int count})> weekly; // oldest first
  final List<ClosingSoonJob> closingSoon;
  final int closingSoonCount;
  final int resumeCount;
  final PrimaryResumeInfo? primaryResume;
  final bool isVerified;
  final String verificationStatus;

  /// The plan shows who viewed the profile (web: `visibility.profile_views`).
  /// True when the server doesn't say.
  final bool profileViewsVisible;

  const DashboardInsightsModel({
    required this.pipelineTotal,
    required this.stages,
    required this.responded,
    this.responseRate,
    required this.weekly,
    required this.closingSoon,
    required this.closingSoonCount,
    required this.resumeCount,
    this.primaryResume,
    required this.isVerified,
    required this.verificationStatus,
    this.profileViewsVisible = true,
  });

  factory DashboardInsightsModel.fromJson(Map<String, dynamic> json) {
    final pipeline = _map(json['pipeline']);
    final closing = _map(json['closing_soon']);
    final resume = _map(json['resume']);
    final primary = resume['primary'];
    final verification = _map(json['verification']);
    final visibility = _map(json['visibility']);
    return DashboardInsightsModel(
      profileViewsVisible: visibility['profile_views'] != false,
      pipelineTotal: _int(pipeline['total']),
      stages: PipelineStages.fromJson(_map(pipeline['stages'])),
      responded: _int(pipeline['responded']),
      responseRate: _intOrNull(
          pipeline['response_rate'] is num
              ? (pipeline['response_rate'] as num).round()
              : pipeline['response_rate']),
      weekly: (json['weekly_applications'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>()
          .map((w) => (
                weekStart:
                    DateTime.tryParse(_str(w['week_start'])) ?? DateTime(2000),
                count: _int(w['count']),
              ))
          .toList(),
      closingSoon: (closing['jobs'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>()
          .map(ClosingSoonJob.fromJson)
          .toList(),
      closingSoonCount: _int(closing['count']),
      resumeCount: _int(resume['count']),
      primaryResume: primary is Map<String, dynamic>
          ? PrimaryResumeInfo(
              name: _str(primary['name']),
              atsScore: _intOrNull(primary['ats_score'] is num
                  ? (primary['ats_score'] as num).round()
                  : primary['ats_score']),
              atsStatus: _str(primary['ats_status']).isNotEmpty
                  ? _str(primary['ats_status'])
                  : 'pending',
            )
          : null,
      isVerified: verification['is_verified'] as bool? ?? false,
      verificationStatus: _str(verification['status']),
    );
  }

  /// Applications an employer could act on (withdrawn ones excluded).
  int get considered => pipelineTotal - stages.withdrawn;
}
