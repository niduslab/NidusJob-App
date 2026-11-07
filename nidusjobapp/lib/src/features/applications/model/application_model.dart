class ApplicationModel {
  final String id;
  final String? jobId;
  final String? jobSlug;
  final String jobTitle;
  final String companyName;
  final String? companyLogoUrl;
  final String jobType;
  final String location;
  final DateTime appliedAt;
  final String status;
  final int? atsMatchScore;
  final String? interviewId;
  final bool isBoosted;
  final DateTime? boostedUntil;

  const ApplicationModel({
    required this.id,
    this.jobId,
    this.jobSlug,
    required this.jobTitle,
    required this.companyName,
    this.companyLogoUrl,
    required this.jobType,
    required this.location,
    required this.appliedAt,
    required this.status,
    this.atsMatchScore,
    this.interviewId,
    this.isBoosted = false,
    this.boostedUntil,
  });

  factory ApplicationModel.fromJson(Map<String, dynamic> json) {
    final contractType = json['contract_type'] as String? ?? '';
    final city = json['city'] as String? ?? '';
    final country = json['country'] as String? ?? '';
    final location =
        [city, country].where((s) => s.isNotEmpty).join(', ');
    final rawLogo = json['company_logo'] as String?;
    final logoUrl =
        (rawLogo != null && rawLogo.isNotEmpty) ? rawLogo : null;

    return ApplicationModel(
      id: json['id'].toString(),
      jobId: (json['job_id'] ?? json['job'])?.toString(),
      jobSlug: json['job_slug'] as String?,
      jobTitle: json['job_title'] as String? ?? '',
      companyName: json['company_name'] as String? ?? '',
      companyLogoUrl: logoUrl,
      jobType: _mapJobType(contractType),
      location: location,
      appliedAt:
          DateTime.tryParse(json['applied_date'] as String? ?? '') ??
              DateTime.now(),
      status: json['application_status'] as String? ?? 'submitted',
      atsMatchScore: json['ats_match_score'] as int?,
      interviewId: json['interview_id']?.toString(),
      isBoosted: json['is_boosted'] as bool? ?? false,
      boostedUntil: DateTime.tryParse(json['boosted_until'] as String? ?? ''),
    );
  }

  static String _mapJobType(String raw) => switch (raw.toLowerCase()) {
        'full_time' || 'full-time' || 'fulltime' => 'Full-time',
        'part_time' || 'part-time' || 'parttime' => 'Part-time',
        'internship' => 'Internship',
        'contract' => 'Contract',
        'freelance' => 'Freelance',
        'temporary' => 'Temporary',
        'in_person' || 'in-person' => 'In Person',
        _ => raw.isNotEmpty ? _toTitleCase(raw) : 'Full-time',
      };

  static String _toTitleCase(String raw) => raw
      .replaceAll('_', ' ')
      .replaceAll('-', ' ')
      .split(' ')
      .where((w) => w.isNotEmpty)
      .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
      .join(' ');

  String get statusLabel => applicationStatusLabel(status);

  String get appliedTimeAgo {
    final diff = DateTime.now().difference(appliedAt);
    if (diff.inDays >= 30) return '${(diff.inDays / 30).floor()}mo ago';
    if (diff.inDays >= 7) return '${(diff.inDays / 7).floor()}w ago';
    if (diff.inDays >= 1) return '${diff.inDays}d ago';
    if (diff.inHours >= 1) return '${diff.inHours}h ago';
    return 'Just now';
  }
}

String applicationStatusLabel(String status) => switch (status) {
      'submitted' => 'Submitted',
      'under_review' => 'In Review',
      'shortlisted' || 'silver_candidate' => 'Shortlisted',
      'interview_scheduled' => 'Interview Scheduled',
      'accepted' => 'Accepted',
      'rejected' => 'Rejected',
      'withdrawn' => 'Withdrawn',
      _ => status
          .split('_')
          .where((w) => w.isNotEmpty)
          .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
          .join(' '),
    };
