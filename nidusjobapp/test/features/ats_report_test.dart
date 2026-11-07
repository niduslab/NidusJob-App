import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/features/resume/model/ats_report_model.dart';
import 'package:nidusjob_mobile/src/features/resume/model/resume_model.dart';

Map<String, dynamic> _resume({Object? ats, String? status}) => {
      'id': 1,
      'slot': 1,
      'resume_file': 'https://cdn/x/cv.pdf',
      'uploaded_at': '2026-11-01T10:00:00Z',
      'ats_scores': ats ?? <String, dynamic>{},
      'ats_status': ?status,
    };

void main() {
  group('ResumeModel ATS status', () {
    test('empty ats_scores → pending, no score, needs scan', () {
      final r = ResumeModel.fromJson(_resume());
      expect(r.atsStatus, 'pending');
      expect(r.atsScore, isNull);
      expect(r.needsAtsScan, isTrue);
    });

    test('old scorer version → outdated (rescan), score hidden', () {
      final r = ResumeModel.fromJson(
          _resume(ats: {'version': 1, 'total_score': 80}));
      expect(r.atsStatus, 'outdated');
      expect(r.atsScore, isNull);
      expect(r.needsAtsScan, isTrue);
    });

    test('v2 report → scored, score shown', () {
      final r = ResumeModel.fromJson(
          _resume(ats: {'version': 2, 'total_score': 72.6}));
      expect(r.atsStatus, 'scored');
      expect(r.atsScore, 73);
    });

    test('server ats_status wins (unreadable)', () {
      final r = ResumeModel.fromJson(_resume(
          ats: {'version': 2, 'total_score': 0}, status: 'unreadable'));
      expect(r.atsUnreadable, isTrue);
      expect(r.atsScore, isNull);
      expect(r.needsAtsScan, isFalse);
    });
  });

  test('grade bands match the backend', () {
    expect(atsGrade(90).label, 'Excellent');
    expect(atsGrade(70).label, 'Good');
    expect(atsGrade(55).label, 'Fair');
    expect(atsGrade(40).label, 'Needs work');
    expect(atsGrade(10).label, 'Poor');
  });

  test('top fixes: biggest loss first, then severity; skips passed/no tip',
      () {
    final report = AtsReport.fromJson({
      'version': 2,
      'checks': [
        {'name': 'a', 'score': 8, 'max_score': 10, 'passed': false,
         'message': '', 'tip': 'fix a', 'severity': 'info'},
        {'name': 'b', 'score': 2, 'max_score': 10, 'passed': false,
         'message': '', 'tip': 'fix b', 'severity': 'warning'},
        {'name': 'c', 'score': 8, 'max_score': 10, 'passed': false,
         'message': '', 'tip': 'fix c', 'severity': 'critical'},
        {'name': 'd', 'score': 10, 'max_score': 10, 'passed': true,
         'message': '', 'tip': 'n/a', 'severity': 'info'},
        {'name': 'e', 'score': 0, 'max_score': 10, 'passed': false,
         'message': '', 'severity': 'critical'},
      ],
    })!;
    expect(report.topFixes.map((c) => c.label), ['b', 'c', 'a']);
  });
}
