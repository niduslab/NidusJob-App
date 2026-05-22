class ChatMessageModel {
  final int id;
  final int senderId;
  final String senderEmail;
  final int recipientId;
  final String content;
  final String messageType;
  final String? fileUrl;
  final String? fileName;
  final DateTime timestamp;
  final bool isRead;
  final bool isPending; // true while optimistically added before server echo

  const ChatMessageModel({
    required this.id,
    required this.senderId,
    required this.senderEmail,
    required this.recipientId,
    required this.content,
    required this.messageType,
    this.fileUrl,
    this.fileName,
    required this.timestamp,
    required this.isRead,
    this.isPending = false,
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) =>
      ChatMessageModel(
        id: (json['id'] as int?) ?? 0,
        senderId: (json['sender_id'] as int?) ?? 0,
        senderEmail: (json['sender_email'] as String?) ?? '',
        recipientId: (json['recipient_id'] as int?) ?? 0,
        content: (json['content'] as String?) ?? '',
        messageType: (json['message_type'] as String?) ?? 'text',
        fileUrl: json['file_url'] as String?,
        fileName: json['file_name'] as String?,
        timestamp:
            DateTime.tryParse((json['timestamp'] as String?) ?? '') ??
                DateTime.now(),
        isRead: (json['is_read'] as bool?) ?? false,
      );
}
