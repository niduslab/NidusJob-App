class EducationModel {
  final int educationId;
  final String degree;
  final String major;
  final String institutionName;
  final String fieldOfStudy;
  final bool isCurrent;
  final String startDate;
  final String? endDate;
  final String? grade;
  final String? description;

  const EducationModel({
    required this.educationId,
    required this.degree,
    required this.major,
    required this.institutionName,
    required this.fieldOfStudy,
    required this.isCurrent,
    required this.startDate,
    this.endDate,
    this.grade,
    this.description,
  });

  factory EducationModel.fromJson(Map<String, dynamic> json) => EducationModel(
        educationId: json['education_id'] as int,
        degree: json['degree'] as String,
        major: json['major'] as String,
        institutionName: json['institution_name'] as String,
        fieldOfStudy: json['field_of_study'] as String,
        isCurrent: json['is_current'] as bool,
        startDate: json['start_date'] as String,
        endDate: json['end_date'] as String?,
        grade: json['grade'] as String?,
        description: json['description'] as String?,
      );

  static const List<Map<String, String>> degreeOptions = [
    {'value': 'high_school', 'label': 'High School'},
    {'value': 'diploma', 'label': 'Diploma'},
    {'value': 'associate', 'label': 'Associate Degree'},
    {'value': 'bachelor', 'label': 'Bachelor Degree'},
    {'value': 'master', 'label': 'Master Degree'},
    {'value': 'phd', 'label': 'PhD'},
    {'value': 'certificate', 'label': 'Certificate'},
    {'value': 'professional', 'label': 'Professional Certification'},
  ];

  static String labelFor(String degree) {
    return degreeOptions.firstWhere(
      (o) => o['value'] == degree,
      orElse: () => {'label': degree},
    )['label']!;
  }

  static const Map<String, List<String>> _majorsByDegree = {
    'high_school': [
      'General',
      'Science',
      'Arts & Humanities',
      'Commerce / Business',
      'Technical / Vocational',
    ],
    'diploma': [
      'Information Technology',
      'Business Administration',
      'Engineering Technology',
      'Healthcare / Nursing',
      'Design & Multimedia',
      'Accounting & Finance',
      'Marketing',
      'Electrical Technology',
    ],
    'associate': [
      'Arts (AA)',
      'Science (AS)',
      'Applied Science (AAS)',
      'Business',
      'Information Technology',
    ],
    'bachelor': [
      'Computer Science',
      'Software Engineering',
      'Information Technology',
      'Business Administration',
      'Marketing',
      'Finance & Economics',
      'Accounting',
      'Civil Engineering',
      'Mechanical Engineering',
      'Electrical Engineering',
      'Medicine / Health Sciences',
      'Law',
      'Education',
      'Psychology',
      'Social Sciences',
      'Architecture',
      'Design / Fine Arts',
      'Mathematics / Statistics',
      'Communication / Media',
      'Biology / Life Sciences',
    ],
    'master': [
      'MBA',
      'Computer Science',
      'Data Science / AI',
      'Software Engineering',
      'Information Systems',
      'Finance',
      'Marketing',
      'Public Administration (MPA)',
      'Education (MEd)',
      'Engineering',
      'Law (LLM)',
      'Psychology',
      'Public Health (MPH)',
      'Cybersecurity',
    ],
    'phd': [
      'Computer Science',
      'Engineering',
      'Business / Management',
      'Data Science / AI',
      'Medicine / Health Sciences',
      'Social Sciences',
      'Education',
      'Mathematics / Statistics',
      'Physics / Chemistry',
      'Biology / Life Sciences',
      'Law',
    ],
    'certificate': [
      'Project Management (PMP)',
      'Digital Marketing',
      'Data Analytics',
      'Cybersecurity',
      'UX / UI Design',
      'Web Development',
      'Cloud Computing',
      'Networking (CCNA/CCNP)',
      'Accounting (CPA/CMA)',
      'Human Resources',
    ],
    'professional': [
      'CPA / CMA (Accounting)',
      'CFA (Finance)',
      'PMP (Project Management)',
      'CISSP / CEH (Cybersecurity)',
      'AWS / Azure / GCP',
      'SHRM (Human Resources)',
      'Six Sigma (Green/Black Belt)',
      'Medical / Clinical License',
      'Bar / Legal License',
    ],
  };

  static List<String> majorsForDegree(String degreeValue) =>
      _majorsByDegree[degreeValue] ?? [];
}
