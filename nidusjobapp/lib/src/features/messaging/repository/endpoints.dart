class MessagingEndpoints {
  static const unreadCount = '/jobs/messages/unread-count/';
  static const conversations = '/jobs/messages/conversations/';
  static String history(int otherUserId) =>
      '/jobs/messages/history/$otherUserId/';
  static String pinned(int otherUserId) =>
      '/jobs/messages/pinned/$otherUserId/';
}
