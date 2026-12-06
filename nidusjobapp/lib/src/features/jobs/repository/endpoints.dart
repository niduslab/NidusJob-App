class JobEndpoints {
  static const recommendForProfile = '/ai/jobs/recommend-for-profile/';
  static String jobDetail(String slug) => '/jobs/posts/$slug/';
  static String keyInsights(int jobId) => '/jobs/posts/$jobId/key-insights/';
  static const matchAnalysis = '/ai/resume-matcher/match/';
  static const toggleSave = '/auth/profile/saved-jobs/toggle/';
  static const allJobs = '/jobs/posts/';
  static const applyForJob = '/jobs/applications/apply/';
  static const applyRequirement = '/auth/profile/jobseeker/apply-requirement/';
  static const generateCoverLetter = '/ai/cover-letter/generate-from-profile/';
  static const generateCoverLetterFromPrimary = '/ai/cover-letter/generate-from-resume/';
  static const generateCoverLetterWithFile = '/ai/cover-letter/generate/';
  static const generateAiResume = '/ai/resume-builder/generate/';
  static const generateAiResumePdf = '/ai/resume-builder/generate-pdf/';
  static String screeningQuestions(int jobId) =>
      '/jobs/posts/$jobId/screening-questions/';
  static const categories = '/jobs/categories/';
  static const requestCategoryAccess = '/jobs/categories/request-access/';
  static const trackExternalLink = '/jobs/external-links/track-click/';
  static const reportJob = '/auth/reports/job-post/';
  static const reportEmployer = '/auth/reports/employer-profile/';
}
