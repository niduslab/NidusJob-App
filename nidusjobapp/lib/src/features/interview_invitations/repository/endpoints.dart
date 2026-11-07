class InterviewInvitationEndpoints {
  const InterviewInvitationEndpoints._();

  static const mine = '/jobs/my-interview-invitations/';
  static String detail(String token) => '/jobs/interview-invitations/$token/';
  static String hold(String token) => '${detail(token)}hold/';
  static String release(String token) => '${detail(token)}release/';
  static String confirm(String token) => '${detail(token)}confirm/';
  static String decline(String token) => '${detail(token)}decline/';
}
