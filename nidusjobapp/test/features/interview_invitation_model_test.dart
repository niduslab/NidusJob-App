import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/model/interview_invitation_model.dart';

void main() {
  test('InvitationRow parses a list row and falls back to employer name', () {
    final r = InvitationRow.fromJson({
      'id': 5,
      'token': 'abc',
      'status': 'pending',
      'interview_title': 'Technical round',
      'duration_minutes': 45,
      'expires_at': '2026-11-10T12:00:00Z',
      'sent_at': '2026-11-07T08:00:00Z',
      'slot_count': 3,
      'employer': {'id': 2, 'full_name': 'NidusLab HR', 'email': 'hr@x.com'},
      'job_title': 'Flutter Developer',
      'company_name': '',
    });
    expect(r.isPending, isTrue);
    expect(r.companyLabel, 'NidusLab HR');
    expect(r.slotCount, 3);
    expect(r.expiresAt!.isUtc, isFalse); // shown in local time
  });

  test('InterviewInvitation sorts slots and resolves accepted start', () {
    final inv = InterviewInvitation.fromJson({
      'id': 9,
      'token': 'tok',
      'status': 'accepted',
      'interview_title': 'HR round',
      'duration_minutes': 30,
      'employer_timezone': 'Asia/Dhaka',
      'meeting_platform': 'google_meet',
      'slots': [
        {
          'id': 2,
          'start_datetime': '2026-11-12T10:00:00Z',
          'end_datetime': '2026-11-12T10:30:00Z',
          'held_by_me': false,
          'held_by_other': false,
        },
        {
          'id': 1,
          'start_datetime': '2026-11-11T10:00:00Z',
          'end_datetime': '2026-11-11T10:30:00Z',
          'held_by_me': false,
          'held_by_other': true,
        },
      ],
      'accepted_slot_id': 2,
      'confirmed_interview': null,
      'employer': {'id': 2, 'full_name': 'HR', 'email': 'hr@x.com'},
      'is_expired': false,
    });
    expect(inv.slots.first.id, 1); // sorted by start
    expect(inv.isPending, isFalse);
    expect(inv.acceptedStart, DateTime.parse('2026-11-12T10:00:00Z').toLocal());
    expect(meetingPlatformLabel(inv.meetingPlatform), 'Google Meet');
  });

  test('pending but past deadline is not actionable', () {
    final inv = InterviewInvitation.fromJson({
      'status': 'pending',
      'is_expired': true,
      'slots': [],
    });
    expect(inv.isPending, isFalse);
  });
}
