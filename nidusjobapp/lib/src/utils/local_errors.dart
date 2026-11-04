/// All client-side error strings live here.
///
/// If a message string appears in this file it came from the app, not the
/// server. If it comes from the server it goes through ApiError instead.
class LocalErrors {
  const LocalErrors._();

  static const unexpected =
      'An unexpected error occurred. Please try again.';
  static const connectionTimeout =
      'Connection timed out. Please check your internet connection.';
  static const noInternet = 'No internet connection.';
  static const serverUnreachable =
      'Could not reach the server. Please try again later.';
  static const serverError =
      'Something went wrong on our side. Please try again later.';
  static const employerNotSupported =
      'This app is for job seekers only. Looking to hire? Visit nidusjob.com — employer app coming soon.';
}
