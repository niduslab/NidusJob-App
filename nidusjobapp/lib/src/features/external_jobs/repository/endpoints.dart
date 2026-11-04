class ExternalJobsEndpoints {
  static const externalSavedJobs = '/auth/profile/external-saved-jobs/';
  static String deleteExternalJob(String id) =>
      '/auth/profile/external-saved-jobs/$id/';
}
