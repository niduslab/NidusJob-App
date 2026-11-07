import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/features/verification/model/verification_model.dart';

Map<String, dynamic> _base({
  String status = 'not_requested',
  bool eligible = true,
  String reason = '',
  List<Map<String, dynamic>> docs = const [],
  List<Map<String, dynamic>> problems = const [],
}) =>
    {
      'id': 1,
      'status': status,
      'status_display': status,
      'is_editable_by_seeker': true,
      'can_resubmit': status == 'rejected',
      'eligibility': {
        'eligible': eligible,
        'profile_completion': eligible ? 100 : 72,
        'reason': reason,
        'missing_fields': eligible
            ? []
            : [
                {'field_name': 'bio', 'label': 'Professional summary'},
                {'field_name': 'phone'},
              ],
      },
      'identity_document_type': 'national_id',
      'is_licensed_professional': false,
      'documents': docs,
      'required_documents': [
        {'doc_type': 'identity_document', 'label': 'Government ID',
         'allows_multiple': false, 'accepted': []},
        {'doc_type': 'academic_certificate', 'label': 'Highest degree',
         'allows_multiple': true, 'accepted': ['Certificate', 'Transcript']},
      ],
      'optional_documents': [
        {'doc_type': 'other', 'label': 'Anything else',
         'allows_multiple': true, 'accepted': []},
      ],
      'submission_problems': problems,
      'events': [],
    };

void main() {
  test('locked before first submission when profile incomplete', () {
    final v = VerificationModel.fromJson(_base(eligible: false));
    expect(v.isLocked, isTrue);
    expect(v.missingFields, ['Professional summary', 'phone']);
    expect(v.profileCompletion, 72);
  });

  test('"no fields configured" reads as not available', () {
    final v = VerificationModel.fromJson(
        _base(eligible: false, reason: 'no_mandatory_fields_configured'));
    expect(v.notConfigured, isTrue);
  });

  test('slots: required first then optional; own docs vs admin-requested', () {
    final v = VerificationModel.fromJson(_base(docs: [
      {'id': 5, 'doc_type': 'identity_document', 'original_filename': 'nid.pdf',
       'status': 'rejected', 'is_uploaded': true, 'is_editable_by_seeker': true,
       'requested_by_admin': false, 'admin_remark': 'Blurry'},
      {'id': 6, 'doc_type': 'other', 'label': 'Bank statement',
       'is_uploaded': false, 'is_editable_by_seeker': true,
       'requested_by_admin': true},
    ]));
    expect(v.slots.map((s) => s.isRequired), [true, true, false]);
    expect(v.slots[1].accepted, ['Certificate', 'Transcript']);
    expect(v.docsOf('identity_document').single.needsReplacing, isTrue);
    expect(v.docsOf('other'), isEmpty);
    expect(v.requestedByAdmin.single.label, 'Bank statement');
  });

  test('submission problems block submit; resubmit for rejected', () {
    final blocked = VerificationModel.fromJson(_base(problems: [
      {'code': 'documents_missing', 'message': 'Upload your degree.'},
    ]));
    expect(blocked.readyToSubmit, isFalse);
    expect(blocked.problems, ['Upload your degree.']);

    final rejected = VerificationModel.fromJson(_base(status: 'rejected'));
    expect(rejected.needsResubmit, isTrue);
    expect(rejected.readyToSubmit, isTrue);
    expect(rejected.isLocked, isFalse);
  });
}
