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
    );
  }

  static String _mapJobType(String raw) => switch (raw) {
        'full_time' => 'Full-time',
        'part_time' => 'Part-time',
        'internship' => 'Internship',
        'contract' => 'Contract',
        'freelance' => 'Freelance',
        _ => raw.isNotEmpty
            ? raw[0].toUpperCase() + raw.substring(1)
            : 'Full-time',
      };

  String get statusLabel => switch (status) {
        'submitted' => 'Submitted',
        'under_review' => 'In Review',
        'shortlisted' || 'silver_candidate' => 'Shortlisted',
        'accepted' => 'Accepted',
        'rejected' => 'Rejected',
        'withdrawn' => 'Withdrawn',
        _ => status,
      };

  String get appliedTimeAgo {
    final diff = DateTime.now().difference(appliedAt);
    if (diff.inDays >= 30) return '${(diff.inDays / 30).floor()}mo ago';
    if (diff.inDays >= 7) return '${(diff.inDays / 7).floor()}w ago';
    if (diff.inDays >= 1) return '${diff.inDays}d ago';
    if (diff.inHours >= 1) return '${diff.inHours}h ago';
    return 'Just now';
  }
}
