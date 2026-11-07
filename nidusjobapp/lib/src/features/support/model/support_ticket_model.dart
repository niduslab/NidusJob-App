/// Support ticket categories — values must match the backend enum.
const supportTicketCategories = <({String value, String label})>[
  (value: 'subscription', label: 'Subscription'),
  (value: 'payment', label: 'Payment'),
  (value: 'bug_report', label: 'Bug Report'),
  (value: 'feature_request', label: 'Feature Request'),
  (value: 'account_issue', label: 'Account Issue'),
  (value: 'technical_issue', label: 'Technical Issue'),
  (value: 'general_inquiry', label: 'General Inquiry'),
  (value: 'other', label: 'Other'),
];

/// Status filter tabs. `null` value = all tickets.
const supportTicketStatuses = <({String? value, String label})>[
  (value: null, label: 'All'),
  (value: 'open', label: 'Open'),
  (value: 'in_progress', label: 'In Progress'),
  (value: 'resolved', label: 'Resolved'),
  (value: 'closed', label: 'Closed'),
];

class TicketUser {
  final int id;
  final String name;
  final String? avatarUrl;

  const TicketUser({required this.id, required this.name, this.avatarUrl});

  factory TicketUser.fromJson(Map<String, dynamic> json) => TicketUser(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: json['name'] as String? ?? '',
        avatarUrl: json['avatar_url'] as String?,
      );
}

class TicketAttachment {
  final int id;
  final String? url;
  final String name;
  final String contentType;
  final int sizeBytes;

  const TicketAttachment({
    required this.id,
    this.url,
    required this.name,
    required this.contentType,
    required this.sizeBytes,
  });

  factory TicketAttachment.fromJson(Map<String, dynamic> json) =>
      TicketAttachment(
        id: (json['id'] as num?)?.toInt() ?? 0,
        url: json['url'] as String?,
        name: json['original_name'] as String? ?? 'file',
        contentType: json['content_type'] as String? ?? '',
        sizeBytes: (json['size_bytes'] as num?)?.toInt() ?? 0,
      );

  bool get isImage => contentType.startsWith('image/');
}

class TicketReply {
  final int id;
  final TicketUser author;
  final bool isAdmin;
  final String body;
  final List<TicketAttachment> attachments;
  final DateTime createdAt;

  const TicketReply({
    required this.id,
    required this.author,
    required this.isAdmin,
    required this.body,
    required this.attachments,
    required this.createdAt,
  });

  factory TicketReply.fromJson(Map<String, dynamic> json) => TicketReply(
        id: (json['id'] as num?)?.toInt() ?? 0,
        author: TicketUser.fromJson(
            (json['author'] as Map<String, dynamic>?) ?? const {}),
        isAdmin: json['is_admin'] as bool? ?? false,
        body: json['body'] as String? ?? '',
        attachments: _attachments(json['attachments']),
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
            DateTime.now(),
      );
}

/// One model for both list rows and the detail view. List responses leave
/// [description], [attachments] and [replies] empty.
class SupportTicketModel {
  final int id;
  final TicketUser user;
  final String subject;
  final String category;
  final String categoryDisplay;
  final String status;
  final String statusDisplay;
  final int replyCount;
  final DateTime? lastReplyAt;
  final bool unread;
  final DateTime createdAt;
  final String description;
  final List<TicketAttachment> attachments;
  final List<TicketReply> replies;

  const SupportTicketModel({
    required this.id,
    required this.user,
    required this.subject,
    required this.category,
    required this.categoryDisplay,
    required this.status,
    required this.statusDisplay,
    required this.replyCount,
    this.lastReplyAt,
    required this.unread,
    required this.createdAt,
    this.description = '',
    this.attachments = const [],
    this.replies = const [],
  });

  factory SupportTicketModel.fromJson(Map<String, dynamic> json) =>
      SupportTicketModel(
        id: (json['id'] as num?)?.toInt() ?? 0,
        user: TicketUser.fromJson(
            (json['user'] as Map<String, dynamic>?) ?? const {}),
        subject: json['subject'] as String? ?? '',
        category: json['category'] as String? ?? 'other',
        categoryDisplay: json['category_display'] as String? ?? '',
        status: json['status'] as String? ?? 'open',
        statusDisplay: json['status_display'] as String? ?? '',
        replyCount: (json['reply_count'] as num?)?.toInt() ?? 0,
        lastReplyAt: DateTime.tryParse(json['last_reply_at'] as String? ?? ''),
        unread: json['unread'] as bool? ?? false,
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
            DateTime.now(),
        description: json['description'] as String? ?? '',
        attachments: _attachments(json['attachments']),
        replies: (json['replies'] as List<dynamic>? ?? const [])
            .cast<Map<String, dynamic>>()
            .map(TicketReply.fromJson)
            .toList(),
      );

  /// Same reference format as the web (e.g. TKT-0042).
  String get ref => 'TKT-${id.toString().padLeft(4, '0')}';

  bool get isResolved => status == 'resolved';

  /// Closed is terminal — the user must open a new ticket.
  bool get isClosed => status == 'closed';

  DateTime get lastActivity => lastReplyAt ?? createdAt;

  SupportTicketModel copyWith({bool? unread}) => SupportTicketModel(
        id: id,
        user: user,
        subject: subject,
        category: category,
        categoryDisplay: categoryDisplay,
        status: status,
        statusDisplay: statusDisplay,
        replyCount: replyCount,
        lastReplyAt: lastReplyAt,
        unread: unread ?? this.unread,
        createdAt: createdAt,
        description: description,
        attachments: attachments,
        replies: replies,
      );
}

List<TicketAttachment> _attachments(Object? raw) =>
    (raw as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>()
        .map(TicketAttachment.fromJson)
        .toList();
