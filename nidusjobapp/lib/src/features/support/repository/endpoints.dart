class SupportEndpoints {
  const SupportEndpoints._();

  static const tickets = '/support/tickets/';
  static const unreadCount = '/support/tickets/unread-count/';
  static String ticket(int id) => '/support/tickets/$id/';
  static String replies(int id) => '/support/tickets/$id/replies/';
  static String reopen(int id) => '/support/tickets/$id/reopen/';
}
