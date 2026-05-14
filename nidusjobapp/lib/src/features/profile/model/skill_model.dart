class SkillModel {
  final int skillId;
  final String skillName;
  final String? proficiencyLevel;
  final int? yearsOfExperience;
  final String? skillsCategory;

  const SkillModel({
    required this.skillId,
    required this.skillName,
    this.proficiencyLevel,
    this.yearsOfExperience,
    this.skillsCategory,
  });

  factory SkillModel.fromJson(Map<String, dynamic> json) => SkillModel(
        skillId: json['skill_id'] as int,
        skillName: json['skill_name'] as String,
        proficiencyLevel: json['proficiency_level'] as String?,
        yearsOfExperience: json['years_of_experience'] as int?,
        skillsCategory: json['skills_category'] as String?,
      );

  // Display labels for UI — send .toLowerCase() to API
  static const List<String> proficiencyOptions = [
    'Beginner',
    'Intermediate',
    'Advanced',
    'Expert',
  ];

  // Parallel label/value lists for category dropdown
  static const List<String> categoryLabels = [
    'Web Development',
    'Data Science',
    'Cloud Computing',
    'Cybersecurity',
    'Project Management',
    'Leadership',
    'Language',
    'Database',
    'Mobile Development',
    'Machine Learning',
    'DevOps',
    'Design',
    'Communication',
    'Analytical',
    'Other',
  ];

  static const List<String> categoryValues = [
    'web_development',
    'data_science',
    'cloud_computing',
    'cybersecurity',
    'project_management',
    'leadership',
    'language',
    'database',
    'mobile_development',
    'machine_learning',
    'devops',
    'design',
    'communication',
    'analytical',
    'other',
  ];

  static String? categoryLabelFromValue(String? value) {
    if (value == null) return null;
    final idx = categoryValues.indexOf(value);
    return idx != -1 ? categoryLabels[idx] : value;
  }

  static String? categoryValueFromLabel(String? label) {
    if (label == null) return null;
    final idx = categoryLabels.indexOf(label);
    return idx != -1 ? categoryValues[idx] : null;
  }
}
