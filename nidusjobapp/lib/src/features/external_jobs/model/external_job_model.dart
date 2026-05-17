class ExternalJobModel {
  final String id;
  final String jobTitle;
  final String companyName;
  final String originalJobUrl;
  final String? jobDescription;
  final String? parsedLocation;
  final String? parsedJobType;
  final String? parsedExperience;
  final List<String> parsedSkills;
  final DateTime? createdAt;

  const ExternalJobModel({
    required this.id,
    required this.jobTitle,
    required this.companyName,
    required this.originalJobUrl,
    this.jobDescription,
    this.parsedLocation,
    this.parsedJobType,
    this.parsedExperience,
    this.parsedSkills = const [],
    this.createdAt,
  });

  factory ExternalJobModel.fromJson(Map<String, dynamic> json) {
    final rawSkills = json['parsed_skills'] as List<dynamic>?;
    return ExternalJobModel(
      id: json['id'].toString(),
      jobTitle: json['job_title'] as String? ?? '',
      companyName: json['company_name'] as String? ?? '',
      originalJobUrl: json['original_job_url'] as String? ?? '',
      jobDescription: json['job_description'] as String?,
      parsedLocation: json['parsed_location'] as String?,
      parsedJobType: json['parsed_job_type'] as String?,
      parsedExperience: json['parsed_experience'] as String?,
      parsedSkills: rawSkills
              ?.map((s) => s.toString().trim())
              .where((s) => s.isNotEmpty)
              .toList() ??
          [],
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? ''),
    );
  }

  String get urlDomain {
    try {
      return Uri.parse(originalJobUrl).host.replaceFirst('www.', '');
    } catch (_) {
      return originalJobUrl;
    }
  }
}
