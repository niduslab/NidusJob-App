import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/features/notifications/model/notification_model.dart';
import 'package:nidusjob_mobile/src/features/support/model/support_ticket_model.dart';

void main() {
  group('SupportTicketModel.fromJson', () {
    test('parses a detail payload with replies and attachments', () {
      final t = SupportTicketModel.fromJson({
        'id': 42,
        'user': {'id': 7, 'name': 'Al Amin', 'user_type': 'job_seeker'},
        'subject': 'Payment not reflected',
        'category': 'payment',
        'category_display': 'Payment',
        'status': 'resolved',
        'status_display': 'Resolved',
        'priority': 'medium',
        'reply_count': 1,
        'last_reply_at': '2026-11-06T10:00:00Z',
        'unread': true,
        'created_at': '2026-11-05T09:00:00Z',
        'description': 'I paid but my plan is still Free.',
        'attachments': [
          {
            'id': 1,
            'url': 'https://cdn.example.com/a.png',
            'original_name': 'receipt.png',
            'content_type': 'image/png',
            'size_bytes': 2048,
          },
        ],
        'replies': [
          {
            'id': 9,
            'author': {'id': 1, 'name': 'Support'},
            'is_admin': true,
            'body': 'Fixed, please check.',
            'attachments': [],
            'created_at': '2026-11-06T10:00:00Z',
          },
        ],
      });

      expect(t.ref, 'TKT-0042');
      expect(t.isResolved, isTrue);
      expect(t.isClosed, isFalse);
      expect(t.attachments.single.isImage, isTrue);
      expect(t.replies.single.isAdmin, isTrue);
      expect(t.lastActivity, DateTime.parse('2026-11-06T10:00:00Z'));
    });

    test('list payload without detail fields uses safe defaults', () {
      final t = SupportTicketModel.fromJson({
        'id': 3,
        'subject': 'Hi',
        'status': 'open',
        'created_at': '2026-11-05T09:00:00Z',
      });
      expect(t.description, isEmpty);
      expect(t.replies, isEmpty);
      expect(t.lastActivity, t.createdAt);
    });
  });

  test('NotificationData reads additional_data.ticket_id', () {
    final d = NotificationData.fromJson({
      'message': 'Support replied',
      'additional_data': {'ticket_id': 42},
    });
    expect(d.ticketId, 42);
    expect(NotificationData.fromJson({'message': ''}).ticketId, isNull);
  });
}
