class ResumeEndpoints {
  static const resumes = '/auth/profile/resumes/';
  static const atsCheck = '/auth/profile/resumes/ats-check/';

  /// The file itself, through the logged-in API (the raw file link may not
  /// be public). Same as the web's download button.
  static String download(int slot) => '/jobs/download-resume/$slot/';
}
