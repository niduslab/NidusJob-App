class WorkExperienceModel {
  final int experienceId;
  final String jobTitle;
  final String companyName;
  final String employmentType;
  final bool isCurrent;
  final String startDate;
  final String? endDate;
  final String? description;

  const WorkExperienceModel({
    required this.experienceId,
    required this.jobTitle,
    required this.companyName,
    required this.employmentType,
    required this.isCurrent,
    required this.startDate,
    this.endDate,
    this.description,
  });

  factory WorkExperienceModel.fromJson(Map<String, dynamic> json) =>
      WorkExperienceModel(
        experienceId: json['experience_id'] as int,
        jobTitle: json['job_title'] as String,
        companyName: json['company_name'] as String,
        employmentType: json['employment_type'] as String,
        isCurrent: json['is_current'] as bool,
        startDate: json['start_date'] as String,
        endDate: json['end_date'] as String?,
        description: json['description'] as String?,
      );

  static String labelFor(String type) {
    const map = {
      'full_time': 'Full-time',
      'part_time': 'Part-time',
      'contract': 'Contract',
      'freelance': 'Freelance',
      'internship': 'Internship',
      'temporary': 'Temporary',
      'volunteer': 'Volunteer',
    };
    return map[type] ?? type;
  }

  static const List<Map<String, String>> typeOptions = [
    {'value': 'full_time', 'label': 'Full-time'},
    {'value': 'part_time', 'label': 'Part-time'},
    {'value': 'contract', 'label': 'Contract'},
    {'value': 'freelance', 'label': 'Freelance'},
    {'value': 'internship', 'label': 'Internship'},
    {'value': 'temporary', 'label': 'Temporary'},
    {'value': 'volunteer', 'label': 'Volunteer'},
  ];
}
