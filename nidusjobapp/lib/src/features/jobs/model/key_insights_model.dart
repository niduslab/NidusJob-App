class JobInsightsData {
  final int totalApplications;
  final int shortlistedCount;
  final int interviewScheduledCount;
  final int profileViewsCount;
  final double avgApplicantExperience;
  final int avgAtsScore;
  final int positionsCount;
  final double applicationsPerPosition;
  final String competitionLevel;
  final int recentApplications24h;
  final int recentApplications7d;
  final DateTime? applicationDeadline;
  final int? daysUntilDeadline;

  const JobInsightsData({
    required this.totalApplications,
    required this.shortlistedCount,
    required this.interviewScheduledCount,
    required this.profileViewsCount,
    required this.avgApplicantExperience,
    required this.avgAtsScore,
    required this.positionsCount,
    required this.applicationsPerPosition,
    required this.competitionLevel,
    required this.recentApplications24h,
    required this.recentApplications7d,
    this.applicationDeadline,
    this.daysUntilDeadline,
  });

  factory JobInsightsData.fromJson(Map<String, dynamic> json) {
    return JobInsightsData(
      totalApplications: _n(json['total_applications']),
      shortlistedCount: _n(json['shortlisted_count']),
      interviewScheduledCount: _n(json['interview_scheduled_count']),
      profileViewsCount: _n(json['profile_views_count']),
      avgApplicantExperience: _d(json['avg_applicant_experience']),
      avgAtsScore: _n(json['avg_ats_score_all_applicants']),
      positionsCount: _n(json['positions_count']),
      applicationsPerPosition: _d(json['applications_per_position']),
      competitionLevel: json['competition_level'] as String? ?? 'medium',
      recentApplications24h: _n(json['recent_applications_24h']),
      recentApplications7d: _n(json['recent_applications_7d']),
      applicationDeadline: json['application_deadline'] != null
          ? DateTime.tryParse(json['application_deadline'] as String)
          : null,
      daysUntilDeadline: json['days_until_deadline'] != null
          ? _n(json['days_until_deadline'])
          : null,
    );
  }

  // Handles both plain numbers and object-style {"value": X, ...} variants
  static int _n(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    if (v is double) return v.round();
    if (v is num) return v.round();
    if (v is Map) {
      final inner = v['value'] ?? v['difference'] ?? v['count'] ?? 0;
      return _n(inner);
    }
    return int.tryParse(v.toString()) ?? 0;
  }

  static double _d(dynamic v) {
    if (v == null) return 0.0;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    if (v is num) return v.toDouble();
    if (v is Map) {
      final inner = v['value'] ?? v['difference'] ?? 0;
      return _d(inner);
    }
    return double.tryParse(v.toString()) ?? 0.0;
  }
}

class YourInsightsData {
  final String applicationStatus;
  final int yourAtsMatchScore;
  final double yourExperienceYears;
  final bool profileViewed;
  final DateTime? profileViewedAt;
  final DateTime? appliedDate;
  final int daysSinceApplied;
  final int avgAtsOfOthers;
  final int yourAtsVsAvg;
  final double yourExperienceVsAvg;

  const YourInsightsData({
    required this.applicationStatus,
    required this.yourAtsMatchScore,
    required this.yourExperienceYears,
    required this.profileViewed,
    this.profileViewedAt,
    this.appliedDate,
    required this.daysSinceApplied,
    required this.avgAtsOfOthers,
    required this.yourAtsVsAvg,
    required this.yourExperienceVsAvg,
  });

  factory YourInsightsData.fromJson(Map<String, dynamic> json) {
    return YourInsightsData(
      applicationStatus: json['application_status'] as String? ?? '',
      yourAtsMatchScore: JobInsightsData._n(json['your_ats_match_score']),
      yourExperienceYears: JobInsightsData._d(json['your_experience_years']),
      profileViewed: json['profile_viewed'] as bool? ?? false,
      profileViewedAt: json['profile_viewed_at'] != null
          ? DateTime.tryParse(json['profile_viewed_at'] as String)
          : null,
      appliedDate: json['applied_date'] != null
          ? DateTime.tryParse(json['applied_date'] as String)
          : null,
      daysSinceApplied: JobInsightsData._n(json['days_since_applied']),
      avgAtsOfOthers: JobInsightsData._n(json['avg_ats_of_other_applicants']),
      yourAtsVsAvg: JobInsightsData._n(json['your_ats_vs_avg']),
      yourExperienceVsAvg: JobInsightsData._d(json['your_experience_vs_avg']),
    );
  }

  String get statusDisplay => switch (applicationStatus.toLowerCase()) {
        'shortlisted' => 'Shortlisted',
        'rejected' => 'Rejected',
        'interview_scheduled' => 'Interview Scheduled',
        'hired' => 'Hired',
        'applied' || 'pending' || '' => 'Applied',
        _ => applicationStatus,
      };
}

class KeyInsightsModel {
  final int jobId;
  final String jobTitle;
  final String companyName;
  final bool hasApplied;
  final JobInsightsData? jobInsights;
  final YourInsightsData? yourInsights;

  const KeyInsightsModel({
    required this.jobId,
    required this.jobTitle,
    required this.companyName,
    required this.hasApplied,
    this.jobInsights,
    this.yourInsights,
  });

  factory KeyInsightsModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? json;
    final rawInsights = data['job_insights'] as Map<String, dynamic>?;
    final rawYours = data['your_insights'] as Map<String, dynamic>?;
    return KeyInsightsModel(
      jobId: (data['job_id'] as num?)?.toInt() ?? 0,
      jobTitle: data['job_title'] as String? ?? '',
      companyName: data['company_name'] as String? ?? '',
      hasApplied: data['has_applied'] as bool? ?? false,
      jobInsights:
          rawInsights != null ? JobInsightsData.fromJson(rawInsights) : null,
      yourInsights:
          rawYours != null ? YourInsightsData.fromJson(rawYours) : null,
    );
  }
}
