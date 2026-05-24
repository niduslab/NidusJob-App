class ApplicationsEndpoints {
  static const myApplications = '/jobs/applications/my-applications/';
  static String interviewDetail(String id) => '/jobs/interviews/$id/';
  static const generateInterviewQuestions =
      '/ai/interview-questions/generate/';
  static String boostApplication(String id) =>
      '/jobs/applications/$id/boost/';
}
