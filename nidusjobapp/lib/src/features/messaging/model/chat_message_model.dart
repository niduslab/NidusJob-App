class ReplyToModel {
  final int id;
  final int senderId;
  final String content;
  final String messageType;
  final String? fileName;

  const ReplyToModel({
    required this.id,
    required this.senderId,
    required this.content,
    required this.messageType,
    this.fileName,
  });

  factory ReplyToModel.fromJson(Map<String, dynamic> json) => ReplyToModel(
        id: (json['id'] as int?) ?? 0,
        senderId: (json['sender_id'] as int?) ?? 0,
        content: (json['content'] as String?) ?? '',
        messageType: (json['message_type'] as String?) ?? 'text',
        fileName: json['file_name'] as String?,
      );
}

class ChatMessageModel {
  final int id;
  final int senderId;
  final String senderEmail;
  final int recipientId;
  final String content;
  final String messageType;
  final String? fileUrl;
  final String? fileName;
  final int? fileSize;
  final String? fileType;
  final DateTime timestamp;
  final bool isRead;
  final bool isPending; // true while optimistically added before server echo
  final bool isEdited;
  final DateTime? editedAt;
  final DateTime? pinnedAt;
  final int? pinnedBy;
  final ReplyToModel? replyTo;

  const ChatMessageModel({
    required this.id,
    required this.senderId,
    required this.senderEmail,
    required this.recipientId,
    required this.content,
    required this.messageType,
    this.fileUrl,
    this.fileName,
    this.fileSize,
    this.fileType,
    required this.timestamp,
    required this.isRead,
    this.isPending = false,
    this.isEdited = false,
    this.editedAt,
    this.pinnedAt,
    this.pinnedBy,
    this.replyTo,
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
        fileSize: json['file_size'] as int?,
        fileType: json['file_type'] as String?,
        timestamp:
            DateTime.tryParse((json['timestamp'] as String?) ?? '') ??
                DateTime.now(),
        isRead: (json['is_read'] as bool?) ?? false,
        isEdited: (json['is_edited'] as bool?) ?? false,
        editedAt: json['edited_at'] != null
            ? DateTime.tryParse(json['edited_at'] as String)
            : null,
        pinnedAt: json['pinned_at'] != null
            ? DateTime.tryParse(json['pinned_at'] as String)
            : null,
        pinnedBy: json['pinned_by'] as int?,
        replyTo: json['reply_to'] != null
            ? ReplyToModel.fromJson(
                json['reply_to'] as Map<String, dynamic>)
            : null,
      );

  ChatMessageModel copyWith({
    int? id,
    int? senderId,
    String? senderEmail,
    int? recipientId,
    String? content,
    String? messageType,
    String? fileUrl,
    String? fileName,
    int? fileSize,
    String? fileType,
    DateTime? timestamp,
    bool? isRead,
    bool? isPending,
    bool? isEdited,
    DateTime? editedAt,
    DateTime? pinnedAt,
    int? pinnedBy,
    ReplyToModel? replyTo,
  }) =>
      ChatMessageModel(
        id: id ?? this.id,
        senderId: senderId ?? this.senderId,
        senderEmail: senderEmail ?? this.senderEmail,
        recipientId: recipientId ?? this.recipientId,
        content: content ?? this.content,
        messageType: messageType ?? this.messageType,
        fileUrl: fileUrl ?? this.fileUrl,
        fileName: fileName ?? this.fileName,
        fileSize: fileSize ?? this.fileSize,
        fileType: fileType ?? this.fileType,
        timestamp: timestamp ?? this.timestamp,
        isRead: isRead ?? this.isRead,
        isPending: isPending ?? this.isPending,
        isEdited: isEdited ?? this.isEdited,
        editedAt: editedAt ?? this.editedAt,
        pinnedAt: pinnedAt ?? this.pinnedAt,
        pinnedBy: pinnedBy ?? this.pinnedBy,
        replyTo: replyTo ?? this.replyTo,
      );
}
