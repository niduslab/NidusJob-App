class ProfileModel {
  final int userId;
  final String? email;
  final String? professionalSummary;
  final String? professionalHeadline;
  final String? currentJobTitle;
  final String? profileImage;
  final int? profileCompleted;

  const ProfileModel({
    required this.userId,
    this.email,
    this.professionalSummary,
    this.professionalHeadline,
    this.currentJobTitle,
    this.profileImage,
    this.profileCompleted,
  });

  factory ProfileModel.fromJson(Map<String, dynamic> json) => ProfileModel(
        userId: json['user_id'] as int,
        email: json['email'] as String?,
        professionalSummary: json['professional_summary'] as String?,
        professionalHeadline: json['professional_headline'] as String?,
        currentJobTitle: json['current_job_title'] as String?,
        profileImage: json['profile_image'] as String?,
        profileCompleted: json['profile_completed'] as int?,
      );

  ProfileModel copyWith({String? professionalSummary}) => ProfileModel(
        userId: userId,
        email: email,
        professionalSummary: professionalSummary ?? this.professionalSummary,
        professionalHeadline: professionalHeadline,
        currentJobTitle: currentJobTitle,
        profileImage: profileImage,
        profileCompleted: profileCompleted,
      );
}
