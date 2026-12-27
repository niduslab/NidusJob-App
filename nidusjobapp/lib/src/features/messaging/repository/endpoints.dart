class MessagingEndpoints {
  static const unreadCount = '/jobs/messages/unread-count/';
  static const conversations = '/jobs/messages/conversations/';
  static String history(int otherUserId) =>
      '/jobs/messages/history/$otherUserId/';
  static String pinned(int otherUserId) =>
      '/jobs/messages/pinned/$otherUserId/';
  // Chat safety (App Store guideline 1.2).
  static const blocks = '/auth/blocks/';
  static String unblock(int userId) => '/auth/blocks/$userId/';
  static const reportUser = '/auth/reports/user/';
}
