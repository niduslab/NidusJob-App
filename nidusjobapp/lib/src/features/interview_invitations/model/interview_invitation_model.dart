/// Status tabs, same order and labels as the web.
const invitationStatusTabs = <({String? value, String label})>[
  (value: null, label: 'All'),
  (value: 'pending', label: 'Action Needed'),
  (value: 'accepted', label: 'Confirmed'),
  (value: 'declined', label: 'Declined'),
  (value: 'expired', label: 'Expired'),
];

String invitationStatusLabel(String status) => switch (status) {
      'pending' => 'Action Needed',
      'accepted' => 'Confirmed',
      'declined' => 'Declined',
      'expired' => 'Expired',
      'rescheduled' => 'Rescheduled',
      'cancelled' => 'Cancelled',
      _ => status,
    };

String meetingPlatformLabel(String platform, {String? location}) =>
    switch (platform) {
      'google_meet' => 'Google Meet',
      'microsoft_teams' => 'Microsoft Teams',
      'zoom' => 'Zoom',
      'phone' => 'Phone call',
      'in_person' =>
        (location != null && location.isNotEmpty) ? location : 'In person',
      _ => platform,
    };

DateTime? _date(Object? v) =>
    v is String ? DateTime.tryParse(v)?.toLocal() : null;

String _str(Object? v) => v is String ? v : '';

class InvitationEmployer {
  final int id;
  final String name;
  final String email;
  final String? avatarUrl;

  const InvitationEmployer({
    required this.id,
    required this.name,
    required this.email,
    this.avatarUrl,
  });

  factory InvitationEmployer.fromJson(Map<String, dynamic>? json) =>
      InvitationEmployer(
        id: (json?['id'] as num?)?.toInt() ?? 0,
        name: _str(json?['full_name']),
        email: _str(json?['email']),
        avatarUrl: json?['profile_picture_url'] as String?,
      );
}

/// Row from GET /jobs/my-interview-invitations/.
class InvitationRow {
  final int id;
  final String token;
  final String status;
  final String title;
  final int durationMinutes;
  final DateTime? expiresAt;
  final DateTime? sentAt;
  final int slotCount;
  final InvitationEmployer employer;
  final String jobTitle;
  final String companyName;
  final DateTime? acceptedStart;
  final DateTime? acceptedEnd;

  const InvitationRow({
    required this.id,
    required this.token,
    required this.status,
    required this.title,
    required this.durationMinutes,
    this.expiresAt,
    this.sentAt,
    required this.slotCount,
    required this.employer,
    required this.jobTitle,
    required this.companyName,
    this.acceptedStart,
    this.acceptedEnd,
  });

  factory InvitationRow.fromJson(Map<String, dynamic> json) => InvitationRow(
        id: (json['id'] as num?)?.toInt() ?? 0,
        token: _str(json['token']),
        status: _str(json['status']),
        title: _str(json['interview_title']),
        durationMinutes: (json['duration_minutes'] as num?)?.toInt() ?? 0,
        expiresAt: _date(json['expires_at']),
        sentAt: _date(json['sent_at']),
        slotCount: (json['slot_count'] as num?)?.toInt() ?? 0,
        employer: InvitationEmployer.fromJson(
            json['employer'] as Map<String, dynamic>?),
        jobTitle: _str(json['job_title']).isNotEmpty
            ? _str(json['job_title'])
            : _str(json['opportunity_title']),
        companyName: _str(json['company_name']),
        acceptedStart: _date(json['accepted_slot_datetime']),
        acceptedEnd: _date(json['accepted_slot_end']),
      );

  bool get isPending => status == 'pending';

  /// Company name, falling back to the employer's name.
  String get companyLabel =>
      companyName.isNotEmpty ? companyName : employer.name;
}

class InvitationSlot {
  final int id;
  final DateTime start;
  final DateTime end;
  final bool heldByMe;
  final bool heldByOther;

  const InvitationSlot({
    required this.id,
    required this.start,
    required this.end,
    required this.heldByMe,
    required this.heldByOther,
  });

  factory InvitationSlot.fromJson(Map<String, dynamic> json) => InvitationSlot(
        id: (json['id'] as num?)?.toInt() ?? 0,
        start: _date(json['start_datetime']) ?? DateTime.now(),
        end: _date(json['end_datetime']) ?? DateTime.now(),
        heldByMe: json['held_by_me'] as bool? ?? false,
        heldByOther: json['held_by_other'] as bool? ?? false,
      );
}

class ConfirmedInterview {
  final int id;
  final DateTime? scheduledDate;
  final int durationMinutes;
  final String meetingPlatform;
  final String meetingLink;
  final String meetingId;
  final String meetingPasscode;
  final String location;
  final String? icsUrl;

  const ConfirmedInterview({
    required this.id,
    this.scheduledDate,
    required this.durationMinutes,
    required this.meetingPlatform,
    required this.meetingLink,
    required this.meetingId,
    required this.meetingPasscode,
    required this.location,
    this.icsUrl,
  });

  factory ConfirmedInterview.fromJson(Map<String, dynamic> json) =>
      ConfirmedInterview(
        id: (json['id'] as num?)?.toInt() ?? 0,
        scheduledDate: _date(json['scheduled_date']),
        durationMinutes: (json['duration_minutes'] as num?)?.toInt() ?? 0,
        meetingPlatform: _str(json['meeting_platform']),
        meetingLink: _str(json['meeting_link']),
        meetingId: _str(json['meeting_id']),
        meetingPasscode: _str(json['meeting_passcode']),
        location: _str(json['location']),
        icsUrl: json['ics_file_url'] as String?,
      );
}

/// Detail from GET /jobs/interview-invitations/{token}/.
class InterviewInvitation {
  final int id;
  final String token;
  final String status;
  final String title;
  final String description;
  final int durationMinutes;
  final String employerTimezone;
  final String meetingPlatform;
  final String meetingLink;
  final String location;
  final DateTime? expiresAt;
  final List<InvitationSlot> slots;
  final int? acceptedSlotId;
  final ConfirmedInterview? confirmed;
  final InvitationEmployer employer;
  final String jobTitle;
  final String companyName;
  final String declineReason;
  final String cancellationReason;
  final bool isExpired;

  const InterviewInvitation({
    required this.id,
    required this.token,
    required this.status,
    required this.title,
    required this.description,
    required this.durationMinutes,
    required this.employerTimezone,
    required this.meetingPlatform,
    required this.meetingLink,
    required this.location,
    this.expiresAt,
    required this.slots,
    this.acceptedSlotId,
    this.confirmed,
    required this.employer,
    required this.jobTitle,
    required this.companyName,
    required this.declineReason,
    required this.cancellationReason,
    required this.isExpired,
  });

  factory InterviewInvitation.fromJson(Map<String, dynamic> json) {
    final slots = (json['slots'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>()
        .map(InvitationSlot.fromJson)
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    final confirmed = json['confirmed_interview'];
    return InterviewInvitation(
      id: (json['id'] as num?)?.toInt() ?? 0,
      token: _str(json['token']),
      status: _str(json['status']),
      title: _str(json['interview_title']),
      description: _str(json['interview_description']),
      durationMinutes: (json['duration_minutes'] as num?)?.toInt() ?? 0,
      employerTimezone: _str(json['employer_timezone']),
      meetingPlatform: _str(json['meeting_platform']),
      meetingLink: _str(json['meeting_link']),
      location: _str(json['location']),
      expiresAt: _date(json['expires_at']),
      slots: slots,
      acceptedSlotId: (json['accepted_slot_id'] as num?)?.toInt(),
      confirmed: confirmed is Map<String, dynamic>
          ? ConfirmedInterview.fromJson(confirmed)
          : null,
      employer: InvitationEmployer.fromJson(
          json['employer'] as Map<String, dynamic>?),
      jobTitle: _str(json['job_title']).isNotEmpty
          ? _str(json['job_title'])
          : _str(json['opportunity_title']),
      companyName: _str(json['company_name']),
      declineReason: _str(json['decline_reason']),
      cancellationReason: _str(json['cancellation_reason']),
      isExpired: json['is_expired'] as bool? ?? false,
    );
  }

  bool get isPending => status == 'pending' && !isExpired;

  String get companyLabel =>
      companyName.isNotEmpty ? companyName : employer.name;

  /// Start time of the accepted slot (confirmed interview wins).
  DateTime? get acceptedStart =>
      confirmed?.scheduledDate ??
      slots.where((s) => s.id == acceptedSlotId).firstOrNull?.start;
}
