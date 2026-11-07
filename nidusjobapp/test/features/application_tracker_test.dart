import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/features/applications/model/application_detail_model.dart';
import 'package:nidusjob_mobile/src/features/applications/model/application_tracker_model.dart';
import 'package:nidusjob_mobile/src/features/subscription/model/plan_access.dart';
import 'package:nidusjob_mobile/src/features/subscription/model/subscription_model.dart';

void main() {
  test('ApplicationDetailModel accepts decimal strings and keyword strings',
      () {
    final d = ApplicationDetailModel.fromJson({
      'id': 293,
      'job': 482,
      'job_title': 'Campus Ambassador',
      'company_name': 'Nidus Job',
      'application_status': 'submitted',
      'ats_match_score': '72.50',
      'matched_keywords': ['Flutter', 'Dart'],
      'missing_keywords': 'Kotlin, Swift',
      'cover_letter': null,
      'resume_url': null,
    });
    expect(d.atsMatchScore, 72.5);
    expect(d.missingKeywords, ['Kotlin', 'Swift']);
    expect(d.coverLetter, isEmpty);
  });

  group('ScreeningAnswerModel', () {
    ScreeningAnswerModel parse(Map<String, dynamic> extra) =>
        ScreeningAnswerModel.fromJson({'question': 3, ...extra});

    test('picks whichever answer field is filled', () {
      expect(parse({'answer_text': 'Five years'}).answer, 'Five years');
      expect(parse({'answer_choice': 'Remote'}).answer, 'Remote');
      expect(parse({'answer_choices': ['A', 'B']}).answer, 'A, B');
      expect(parse({'answer_boolean': false}).answer, 'No');
      expect(parse({}).answer, '—');
    });

    test('falls back to a numbered question label', () {
      expect(parse({}).question, 'Question 3');
      expect(parse({'question_text': 'Why us?'}).question, 'Why us?');
    });
  });

  test('ApplicationTrackerModel parses timeline, engagement, pipeline', () {
    final t = ApplicationTrackerModel.fromJson({
      'application_status': 'under_review',
      'rank_bucket': 'top_25',
      'timeline': [
        {'key': 'applied', 'label': 'Applied', 'reached': true,
         'reached_at': '2026-11-01T10:00:00Z'},
        {'key': 'resume_reviewed', 'label': 'Resume Reviewed',
         'reached': true, 'reached_at': '2026-11-02T10:00:00Z'},
        {'key': 'matching_pool', 'label': 'Matching Pool', 'reached': false,
         'rank_bucket': 'top_25'},
      ],
      'status_log': [
        {'status': 'under_review', 'previous_status': 'submitted',
         'changed_at': '2026-11-02T10:00:00Z'},
      ],
      'resume_views': {'count': 2, 'last_viewed_at': null, 'history': []},
      'engagement': {
        'profile': {'count': 1, 'last_viewed_at': null, 'history': []},
        'cover_letter': {'count': 0, 'last_viewed_at': null, 'history': []},
      },
      'pipeline': {'submitted': 10, 'shortlisted': 3, 'hired': 1},
      'ai_evaluation': {'available': false, 'scored_candidates': 0},
      'job_health': {'total_applicants': 14, 'days_until_deadline': 5,
                     'is_closed': false, 'is_employer_sleeping': true},
    });

    expect(t.currentStageIndex, 2);
    expect(rankBucketLabel(t.timeline[2].rankBucket), 'Top 25%');
    // Falls back to top-level resume_views when engagement.resume is absent.
    expect(t.resumeViews.count, 2);
    expect(t.pipeline.first, (label: 'Submitted', count: 10));
    expect(t.pipeline.firstWhere((p) => p.label == 'Interview').count, 0);
    expect(t.jobHealth.isEmployerSleeping, isTrue);
    expect(t.ai.available, isFalse);
  });

  group('planFlagAccess (tracker gate)', () {
    CurrentSubscriptionModel data({bool? flag, bool withSub = true}) =>
        CurrentSubscriptionModel.fromJson({
          'subscription': withSub
              ? {
                  'id': 1,
                  'plan': {
                    'id': 1,
                    'tier': 'standard',
                    'anti_ghosting_tracker_enabled': ?flag,
                  },
                }
              : null,
          'credits': <String, dynamic>{},
        });

    PlanAccessReason reason(CurrentSubscriptionModel? d) =>
        planFlagAccess(d, (p) => p.antiGhostingTrackerEnabled).reason;

    test('unknown never blocks', () {
      expect(reason(null), PlanAccessReason.allowed);
    });
    test('no plan / flag off / flag on', () {
      expect(reason(data(withSub: false)), PlanAccessReason.noSubscription);
      expect(reason(data()), PlanAccessReason.notInPlan);
      expect(reason(data(flag: true)), PlanAccessReason.allowed);
    });
  });
}
