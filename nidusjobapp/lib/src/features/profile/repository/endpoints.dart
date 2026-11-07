class ProfileEndpoints {
  static const profile = '/auth/profile/jobseeker/';
  static const deleteAvatar = '/auth/profile/jobseeker/delete-avatar/';
  static const completionBreakdown = '/auth/profile/jobseeker/completion-breakdown/';
  static const fieldRequirements =
      '/auth/profile/jobseeker/field-requirements/';
  static const workExperience = '/auth/profile/work-experience/';
  static String workExperienceById(int id) => '/auth/profile/work-experience/$id/';
  static const education = '/auth/profile/education/';
  static String educationById(int id) => '/auth/profile/education/$id/';
  static const skills = '/auth/profile/skills/';
  static String skillById(int id) => '/auth/profile/skills/$id/';
  static const projects = '/auth/profile/projects/';
  static String projectById(int id) => '/auth/profile/projects/$id/';
  static const certifications = '/auth/profile/certifications/';
  static String certificationById(int id) => '/auth/profile/certifications/$id/';
  static const cvParserOneClick =
      '/ai/cv-parser/one-click-profile-creation/parse/';
}
