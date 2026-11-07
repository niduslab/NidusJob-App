import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/features/dashboard/model/dashboard_insights_model.dart';

void main() {
  test('parses insights; plan-hidden stages stay null', () {
    final m = DashboardInsightsModel.fromJson({
      'visibility': {'profile_views': false, 'shortlist': false},
      'pipeline': {
        'total': 10,
        'stages': {
          'awaiting': 4, 'viewed': null, 'shortlisted': null,
          'interview': 2, 'offer': 1, 'kept_on_file': 0,
          'rejected': 2, 'withdrawn': 1,
        },
        'responded': 5,
        'response_rate': 55.6,
      },
      'weekly_applications': [
        {'week_start': '2026-08-17', 'count': 0},
        {'week_start': '2026-11-02', 'count': 3},
      ],
      'closing_soon': {
        'count': 1,
        'jobs': [
          {'job_id': 7, 'job_title': 'Designer', 'company_name': 'X',
           'application_deadline': '2026-11-08', 'hours_left': 5},
        ],
      },
      'resume': {
        'count': 1,
        'primary': {'id': 1, 'name': 'cv.pdf', 'ats_score': null,
                    'ats_status': 'outdated', 'uploaded_at': '2026-11-01'},
      },
      'verification': {'is_verified': false, 'status': 'not_started'},
    });

    expect(m.stages.viewed, isNull);
    expect(m.stages.shortlisted, isNull);
    expect(m.responseRate, 56);
    expect(m.considered, 9);
    expect(m.weekly.last.count, 3);
    expect(m.closingSoon.single.timeLeft, (text: '5h left', urgent: true));
    expect(m.primaryResume!.atsStatus, 'outdated');
    expect(m.primaryResume!.atsScore, isNull);
  });

  test('time-left wording matches web', () {
    ClosingSoonJob j(int h) => ClosingSoonJob(
        jobId: 1, title: '', company: '', hoursLeft: h);
    expect(j(0).timeLeft.text, 'Closes within the hour');
    expect(j(30).timeLeft, (text: '1 day left', urgent: false));
    expect(j(72).timeLeft.text, '3 days left');
  });

  test('empty payload → safe defaults', () {
    final m = DashboardInsightsModel.fromJson({});
    expect(m.pipelineTotal, 0);
    expect(m.responseRate, isNull);
    expect(m.primaryResume, isNull);
    expect(m.weekly, isEmpty);
  });
}
