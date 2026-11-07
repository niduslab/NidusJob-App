class ApplicationsEndpoints {
  static const myApplications = '/jobs/applications/my-applications/';
  static String interviewDetail(String id) => '/jobs/interviews/$id/';
  static const generateInterviewQuestions =
      '/ai/interview-questions/generate/';
  static String boostApplication(String id) =>
      '/jobs/applications/$id/boost/';
  static String withdrawApplication(String id) => '/jobs/applications/$id/';
  static const checkApplied = '/jobs/applications/check/';
  static String submitScreeningAnswers(String id) =>
      '/jobs/applications/$id/screening-answers/submit/';
  static String detail(String id) => '/jobs/applications/$id/';
  static String screeningAnswers(String id) =>
      '/jobs/applications/$id/screening-answers/';
  static String tracker(String id) => '/jobs/applications/$id/tracker/';
}
