class JobEndpoints {
  static const recommendForProfile = '/ai/jobs/recommend-for-profile/';
  static String jobDetail(String slug) => '/jobs/posts/$slug/';
  static const toggleSave = '/auth/profile/saved-jobs/toggle/';
  static const allJobs = '/jobs/posts/';
  static const applyForJob = '/jobs/applications/apply/';
}
