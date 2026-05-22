class ConversationModel {
  final int userId;
  final String userFullName;
  final String userEmail;
  final String lastMessage;
  final DateTime lastMessageTime;
  final int unreadCount;
  final String lastMessageType;

  const ConversationModel({
    required this.userId,
    required this.userFullName,
    required this.userEmail,
    required this.lastMessage,
    required this.lastMessageTime,
    required this.unreadCount,
    required this.lastMessageType,
  });

  factory ConversationModel.fromJson(Map<String, dynamic> json) =>
      ConversationModel(
        userId: (json['user_id'] as int?) ?? 0,
        userFullName: (json['user_full_name'] as String?) ?? '',
        userEmail: (json['user_email'] as String?) ?? '',
        lastMessage: (json['last_message'] as String?) ?? '',
        lastMessageTime: DateTime.tryParse(
                (json['last_message_time'] as String?) ?? '') ??
            DateTime.now(),
        unreadCount: (json['unread_count'] as int?) ?? 0,
        lastMessageType: (json['last_message_type'] as String?) ?? 'text',
      );

  ConversationModel copyWith({int? unreadCount, String? lastMessage, DateTime? lastMessageTime}) =>
      ConversationModel(
        userId: userId,
        userFullName: userFullName,
        userEmail: userEmail,
        lastMessage: lastMessage ?? this.lastMessage,
        lastMessageTime: lastMessageTime ?? this.lastMessageTime,
        unreadCount: unreadCount ?? this.unreadCount,
        lastMessageType: lastMessageType,
      );

  String get initials {
    final parts = userFullName.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    if (parts.isNotEmpty && parts[0].isNotEmpty) return parts[0][0].toUpperCase();
    return '?';
  }
}
