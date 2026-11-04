class SearchEndpoints {
  static const searchJobs = '/ai/search/jobs/';
  static const searchHistory = '/ai/search/history/';
  static const popularQueries = '/ai/search/popular-queries/';
  static String searchById(String id) => '/ai/search/jobs/$id/';
}
