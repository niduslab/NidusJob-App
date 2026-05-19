class ProjectModel {
  final int projectId;
  final String projectName;
  final String projectDescription;
  final List<String> technologiesUsed;
  final bool isOngoing;
  final String startDate;
  final String? endDate;
  final String? projectUrl;
  final String? githubUrl;

  const ProjectModel({
    required this.projectId,
    required this.projectName,
    required this.projectDescription,
    required this.technologiesUsed,
    required this.isOngoing,
    required this.startDate,
    this.endDate,
    this.projectUrl,
    this.githubUrl,
  });

  factory ProjectModel.fromJson(Map<String, dynamic> json) => ProjectModel(
        projectId: json['project_id'] as int,
        projectName: json['project_name'] as String,
        projectDescription: json['project_description'] as String,
        technologiesUsed: (json['technologies_used'] as List<dynamic>)
            .map((e) => e.toString())
            .toList(),
        isOngoing: json['is_ongoing'] as bool,
        startDate: json['start_date'] as String,
        endDate: json['end_date'] as String?,
        projectUrl: json['project_url'] as String?,
        githubUrl: json['github_url'] as String?,
      );
}
