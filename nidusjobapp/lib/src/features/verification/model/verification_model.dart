// GET/PATCH /auth/verification/jobseeker/ (+ documents/, submit/, resubmit/).
// Mirrors web services/jobseeker/verification.ts. The server decides what is
// required; the app only renders what it reports.

String _s(Object? v) => v is String ? v : '';
int _i(Object? v) =>
    v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? 0;
DateTime? _d(Object? v) =>
    v is String ? DateTime.tryParse(v)?.toLocal() : null;
List<Map<String, dynamic>> _maps(Object? v) =>
    (v as List<dynamic>? ?? const []).whereType<Map<String, dynamic>>().toList();

const identityDocType = 'identity_document';

const identityTypeOptions = <({String value, String label})>[
  (value: 'passport', label: 'Passport'),
  (value: 'national_id', label: 'National ID card'),
  (value: 'other_gov_id', label: 'Other government photo ID'),
];

class VerificationSlot {
  final String docType;
  final String label;
  final bool allowsMultiple;
  final List<String> accepted;
  final bool isRequired;

  const VerificationSlot({
    required this.docType,
    required this.label,
    required this.allowsMultiple,
    required this.accepted,
    required this.isRequired,
  });

  factory VerificationSlot.fromJson(Map<String, dynamic> j,
          {required bool isRequired}) =>
      VerificationSlot(
        docType: _s(j['doc_type']),
        label: _s(j['label']),
        allowsMultiple: j['allows_multiple'] as bool? ?? false,
        accepted: (j['accepted'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(),
        isRequired: isRequired,
      );
}

class VerificationDocument {
  final int id;
  final String docType;
  final String label;
  final String filename;
  final int sizeBytes;
  final String status; // pending | accepted | rejected
  final String adminRemark;
  final bool requestedByAdmin;
  final bool isUploaded;
  final bool isEditable;

  const VerificationDocument({
    required this.id,
    required this.docType,
    required this.label,
    required this.filename,
    required this.sizeBytes,
    required this.status,
    required this.adminRemark,
    required this.requestedByAdmin,
    required this.isUploaded,
    required this.isEditable,
  });

  factory VerificationDocument.fromJson(Map<String, dynamic> j) =>
      VerificationDocument(
        id: _i(j['id']),
        docType: _s(j['doc_type']),
        label: _s(j['display_label']).isNotEmpty
            ? _s(j['display_label'])
            : _s(j['label']),
        filename: _s(j['original_filename']),
        sizeBytes: _i(j['size_bytes']),
        status: _s(j['status']),
        adminRemark: _s(j['admin_remark']),
        requestedByAdmin: j['requested_by_admin'] as bool? ?? false,
        isUploaded: j['is_uploaded'] as bool? ?? false,
        isEditable: j['is_editable_by_seeker'] as bool? ?? false,
      );

  /// A file the reviewer rejected that the seeker can still replace.
  bool get needsReplacing => isUploaded && status == 'rejected' && isEditable;
}

class VerificationEvent {
  final String typeDisplay;
  final String message;
  final DateTime? createdAt;

  const VerificationEvent({
    required this.typeDisplay,
    required this.message,
    this.createdAt,
  });

  factory VerificationEvent.fromJson(Map<String, dynamic> j) =>
      VerificationEvent(
        typeDisplay: _s(j['event_type_display']),
        message: _s(j['message']),
        createdAt: _d(j['created_at']),
      );
}

class VerificationModel {
  final String status;
  final String statusDisplay;
  final DateTime? submittedAt;
  final DateTime? verifiedAt;
  final String adminMessage;
  final DateTime? additionalDeadline;
  final bool isEditable;
  final bool canResubmit;
  // Eligibility (100%-profile gate).
  final bool eligible;
  final int profileCompletion;
  final String eligibilityReason;
  final List<String> missingFields;
  // About you.
  final String identityDocumentType;
  final bool isLicensedProfessional;
  final String credentialIssuer;
  final String credentialId;
  final String socialProfileUrl;
  // Documents.
  final List<VerificationDocument> documents;
  final List<VerificationSlot> slots; // required first, then optional
  final List<String> problems; // submission_problems messages
  final List<String> problemCodes;
  final List<VerificationEvent> events;

  const VerificationModel({
    required this.status,
    required this.statusDisplay,
    this.submittedAt,
    this.verifiedAt,
    required this.adminMessage,
    this.additionalDeadline,
    required this.isEditable,
    required this.canResubmit,
    required this.eligible,
    required this.profileCompletion,
    required this.eligibilityReason,
    required this.missingFields,
    required this.identityDocumentType,
    required this.isLicensedProfessional,
    required this.credentialIssuer,
    required this.credentialId,
    required this.socialProfileUrl,
    required this.documents,
    required this.slots,
    required this.problems,
    required this.problemCodes,
    required this.events,
  });

  factory VerificationModel.fromJson(Map<String, dynamic> j) {
    final elig = j['eligibility'] is Map<String, dynamic>
        ? j['eligibility'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final problems = _maps(j['submission_problems']);
    return VerificationModel(
      status: _s(j['status']).isNotEmpty ? _s(j['status']) : 'not_requested',
      statusDisplay: _s(j['status_display']),
      submittedAt: _d(j['submitted_at']),
      verifiedAt: _d(j['verified_at']),
      adminMessage: _s(j['admin_message']),
      additionalDeadline: _d(j['additional_deadline']),
      isEditable: j['is_editable_by_seeker'] as bool? ?? false,
      canResubmit: j['can_resubmit'] as bool? ?? false,
      eligible: elig['eligible'] as bool? ?? false,
      profileCompletion: _i(elig['profile_completion']),
      eligibilityReason: _s(elig['reason']),
      missingFields: _maps(elig['missing_fields'])
          .map((f) => _s(f['label']).isNotEmpty ? _s(f['label']) : _s(f['field_name']))
          .toList(),
      identityDocumentType: _s(j['identity_document_type']),
      isLicensedProfessional: j['is_licensed_professional'] as bool? ?? false,
      credentialIssuer: _s(j['credential_issuer']),
      credentialId: _s(j['credential_id']),
      socialProfileUrl: _s(j['social_profile_url']),
      documents:
          _maps(j['documents']).map(VerificationDocument.fromJson).toList(),
      slots: [
        ..._maps(j['required_documents'])
            .map((m) => VerificationSlot.fromJson(m, isRequired: true)),
        ..._maps(j['optional_documents'])
            .map((m) => VerificationSlot.fromJson(m, isRequired: false)),
      ],
      problems: problems.map((p) => _s(p['message'])).where((m) => m.isNotEmpty).toList(),
      problemCodes: problems.map((p) => _s(p['code'])).toList(),
      events: _maps(j['events']).map(VerificationEvent.fromJson).toList(),
    );
  }

  bool get isVerified => status == 'verified';
  bool get isInReview => status == 'pending' || status == 'under_review';
  bool get needsResubmit =>
      status == 'rejected' || status == 'additional_required';

  /// Profile gate before the first submission.
  bool get isLocked => !eligible && status == 'not_requested';

  /// Admin hasn't configured mandatory fields — "not available yet".
  bool get notConfigured =>
      eligibilityReason == 'no_mandatory_fields_configured';

  /// The seeker's own files of a type (admin-requested ones listed apart).
  List<VerificationDocument> docsOf(String docType) => documents
      .where((d) => d.docType == docType && !d.requestedByAdmin)
      .toList();

  List<VerificationDocument> get requestedByAdmin =>
      documents.where((d) => d.requestedByAdmin).toList();

  /// Server says nothing blocks submission.
  bool get readyToSubmit => problems.isEmpty && problemCodes.isEmpty;
}
