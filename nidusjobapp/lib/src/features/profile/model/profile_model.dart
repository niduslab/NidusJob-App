class CompletionSection {
  final String key;
  final String label;
  final int score;
  final int max;
  final int percentage;

  const CompletionSection({
    required this.key,
    required this.label,
    required this.score,
    required this.max,
    required this.percentage,
  });

  factory CompletionSection.fromEntry(String key, Map<String, dynamic> json) =>
      CompletionSection(
        key: key,
        label: json['label'] as String? ?? key,
        score: (json['score'] as num?)?.toInt() ?? 0,
        max: (json['max'] as num?)?.toInt() ?? 0,
        percentage: (json['percentage'] as num?)?.toInt() ?? 0,
      );

  bool get isComplete => percentage >= 100;
}

class CompletionBreakdown {
  final int totalCompletion;
  final List<CompletionSection> sections;

  const CompletionBreakdown({
    required this.totalCompletion,
    required this.sections,
  });

  factory CompletionBreakdown.fromJson(Map<String, dynamic> json) {
    final raw = json['breakdown'] as Map<String, dynamic>? ?? {};
    final sections = raw.entries
        .map((e) => CompletionSection.fromEntry(
            e.key, e.value as Map<String, dynamic>))
        .toList();
    return CompletionBreakdown(
      totalCompletion: (json['total_completion'] as num?)?.toInt() ?? 0,
      sections: sections,
    );
  }
}

class ProfileModel {
  final int userId;
  final String? email;
  final String? professionalSummary;
  final String? professionalHeadline;
  final String? currentJobTitle;
  final String? profileImage;
  final int? profileCompleted;
  /// Verified-candidate badge (approved job-seeker verification).
  final bool isVerified;
  final bool oneClickProfileCreationDone;
  final String? oneClickProfileCreationDoneAt;
  final String? fullName;
  final String? phoneNumber;
  final String? currentCompany;
  final int? yearsOfExperience;
  final String? currentSalary;
  final String? expectedSalary;
  final String? dateOfBirth;
  final String? gender;
  final String? address;
  final String? city;
  final String? state;
  final String? zipCode;
  final String? linkedinUrl;
  final String? githubUrl;
  final String? portfolioUrl;
  final List<String> preferredJobTypes;
  final List<String> preferredLocations;
  final CompletionBreakdown? completionBreakdown;

  const ProfileModel({
    required this.userId,
    this.email,
    this.professionalSummary,
    this.professionalHeadline,
    this.currentJobTitle,
    this.profileImage,
    this.profileCompleted,
    this.isVerified = false,
    this.oneClickProfileCreationDone = false,
    this.oneClickProfileCreationDoneAt,
    this.fullName,
    this.phoneNumber,
    this.currentCompany,
    this.yearsOfExperience,
    this.currentSalary,
    this.expectedSalary,
    this.dateOfBirth,
    this.gender,
    this.address,
    this.city,
    this.state,
    this.zipCode,
    this.linkedinUrl,
    this.githubUrl,
    this.portfolioUrl,
    this.preferredJobTypes = const [],
    this.preferredLocations = const [],
    this.completionBreakdown,
  });

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    final urls = (json['profile_urls'] as List<dynamic>?) ?? [];
    String? urlAt(int i) {
      if (urls.length <= i) return null;
      final v = urls[i] as String?;
      return (v != null && v.isNotEmpty) ? v : null;
    }

    return ProfileModel(
      userId: json['user_id'] as int,
      email: json['email'] as String?,
      professionalSummary: json['professional_summary'] as String?,
      professionalHeadline: json['professional_headline'] as String?,
      currentJobTitle: json['current_job_title'] as String?,
      profileImage: json['profile_image'] as String?,
      profileCompleted: json['profile_completed'] as int?,
      isVerified: json['is_verified'] as bool? ?? false,
      oneClickProfileCreationDone:
          json['one_click_profile_creation_done'] as bool? ?? false,
      oneClickProfileCreationDoneAt:
          json['one_click_profile_creation_done_at'] as String?,
      fullName: json['full_name'] as String?,
      phoneNumber: json['phone_number'] as String?,
      currentCompany: json['current_company'] as String?,
      yearsOfExperience: (json['years_of_experience'] as num?)?.toInt(),
      currentSalary: json['current_salary']?.toString(),
      expectedSalary: json['expected_salary']?.toString(),
      dateOfBirth: json['date_of_birth'] as String?,
      gender: json['gender'] as String?,
      address: json['address'] as String?,
      city: json['city'] as String?,
      state: json['state'] as String?,
      zipCode: json['zip_code'] as String?,
      linkedinUrl: urlAt(0),
      githubUrl: urlAt(1),
      portfolioUrl: urlAt(2),
      preferredJobTypes:
          (json['preferred_job_types'] as List<dynamic>?)?.cast<String>() ?? [],
      preferredLocations:
          (json['preferred_locations'] as List<dynamic>?)?.cast<String>() ?? [],
      completionBreakdown: json['profile_completion_breakdown'] != null
          ? CompletionBreakdown.fromJson(
              json['profile_completion_breakdown'] as Map<String, dynamic>)
          : null,
    );
  }

  ProfileModel copyWith({
    String? professionalSummary,
    String? professionalHeadline,
    String? currentJobTitle,
    String? profileImage,
    String? fullName,
    String? phoneNumber,
    String? currentCompany,
    int? yearsOfExperience,
    String? currentSalary,
    String? expectedSalary,
    String? dateOfBirth,
    String? gender,
    String? address,
    String? city,
    String? state,
    String? zipCode,
    String? linkedinUrl,
    String? githubUrl,
    String? portfolioUrl,
    List<String>? preferredJobTypes,
    List<String>? preferredLocations,
  }) =>
      ProfileModel(
        userId: userId,
        email: email,
        professionalSummary: professionalSummary ?? this.professionalSummary,
        professionalHeadline: professionalHeadline ?? this.professionalHeadline,
        currentJobTitle: currentJobTitle ?? this.currentJobTitle,
        profileImage: profileImage ?? this.profileImage,
        profileCompleted: profileCompleted,
        isVerified: isVerified,
        oneClickProfileCreationDone: oneClickProfileCreationDone,
        oneClickProfileCreationDoneAt: oneClickProfileCreationDoneAt,
        fullName: fullName ?? this.fullName,
        phoneNumber: phoneNumber ?? this.phoneNumber,
        currentCompany: currentCompany ?? this.currentCompany,
        yearsOfExperience: yearsOfExperience ?? this.yearsOfExperience,
        currentSalary: currentSalary ?? this.currentSalary,
        expectedSalary: expectedSalary ?? this.expectedSalary,
        dateOfBirth: dateOfBirth ?? this.dateOfBirth,
        gender: gender ?? this.gender,
        address: address ?? this.address,
        city: city ?? this.city,
        state: state ?? this.state,
        zipCode: zipCode ?? this.zipCode,
        linkedinUrl: linkedinUrl ?? this.linkedinUrl,
        githubUrl: githubUrl ?? this.githubUrl,
        portfolioUrl: portfolioUrl ?? this.portfolioUrl,
        preferredJobTypes: preferredJobTypes ?? this.preferredJobTypes,
        preferredLocations: preferredLocations ?? this.preferredLocations,
        completionBreakdown: completionBreakdown,
      );
}
