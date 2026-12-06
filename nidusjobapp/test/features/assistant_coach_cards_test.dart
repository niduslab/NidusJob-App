import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/const/app_theme.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/assistant_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/assistant_cards.dart';

/// Card payloads as the server sends them (web `services/jobseeker/assistant.ts`).
final cards = <Map<String, dynamic>>[
  {
    'type': 'cv_list',
    'cvs': [
      {'id': 1, 'slot': 1, 'name': 'Main CV — Flutter developer 2026', 'primary': true,
        'uploaded': '2026-11-01', 'ats_score': 82, 'ats_status': 'scored'},
      {'id': 2, 'slot': 2, 'name': 'Sales CV', 'primary': false, 'ats_score': 54},
    ],
    'free_slots': 1,
    'url': '/jobseeker/resume',
  },
  {
    'type': 'cv_improved',
    'job_title': 'Senior Flutter Developer',
    'company': 'Nidus Lab',
    'builder_url': '/jobseeker/ai-resume-builder/11',
    'before': {'name': 'Main CV', 'score': 58},
    'after': {'name': 'Main CV (Nidus Lab)', 'score': 86, 'grade': 'Strong'},
    'fixes_left': [{'check': 'Add a short summary at the top', 'gain': 4}],
    'saved': true,
  },
  {
    'type': 'job_compare',
    'jobs': [
      {'job_id': 11, 'title': 'Senior Flutter Developer', 'company': 'Nidus Lab',
        'url': '/jobs/a-11', 'location': 'Dhaka', 'work_mode': 'Hybrid',
        'salary_min': '60000', 'salary_max': 90000, 'currency': 'BDT',
        'experience_min': 3, 'experience_max': 5, 'education': 'BSc in CSE',
        'deadline': '2026-12-01', 'skills_have': ['Flutter', 'Dart'],
        'skills_missing': ['Kotlin'], 'external': false, 'applied': false,
        'reply': {'rate': 0.8, 'days': 3, 'tone': 'good', 'label': 'Replies in ~3 days'}},
      {'job_id': 12, 'title': 'Mobile Engineer', 'company': 'UNA Mart',
        'url': '/jobs/b-12', 'location': null, 'salary_min': null, 'salary_max': null,
        'external': true, 'applied': false,
        'risk': {'level': 'caution', 'reasons': ['Asks for a fee to apply']}},
    ],
  },
  {
    'type': 'job_warning', 'job_id': 12, 'level': 'high',
    'reasons': ['Asks you to pay a registration fee', 'Uses a personal email'],
    'title': 'Data Entry (Work from home)', 'company': 'Quick Jobs BD',
  },
  {'type': 'memory', 'action': 'saved', 'id': 3, 'text': 'Prefers remote jobs in Dhaka'},
  {'type': 'memory', 'action': 'forgot', 'text': 'Avoid UNA Mart'},
  {
    'type': 'rejection_help', 'application_id': 5, 'job_id': 11,
    'job': 'Senior Flutter Developer', 'company': 'Nidus Lab',
    'skills': {'have': ['Flutter'], 'missing': ['Kotlin', 'CI/CD']},
    'experience': {'needed': 4, 'yours': 2, 'gap': 2},
    'education': {'needed': 'BSc in CSE', 'yours': 'BSc in CSE', 'ok': true},
    'cv_missing_keywords': ['Riverpod', 'unit tests'],
    'tips': ['Add your Play Store apps to your CV.'],
    'better_fits': [
      {'job_id': 21, 'title': 'Flutter Developer', 'company': 'Acme', 'url': '/jobs/c-21', 'match': 84},
    ],
  },
  {
    'type': 'salary', 'title': 'Flutter Developer', 'currency': 'BDT', 'city': 'Dhaka',
    'scope': 'city', 'jobs': 18, 'low': 40000, 'median': 65000, 'high': 120000,
    'min': 25000, 'max': 200000, 'yours': {'expected': 80000, 'current': null},
    'note': 'Amounts as posted, usually per month.',
  },
  {
    'type': 'career_path', 'from': 'Junior Flutter Developer', 'years': 2,
    'target': 'Mobile Team Lead',
    'steps': [
      {'title': 'Senior Flutter Developer', 'when': 'In 1–2 years',
        'why': 'Own features end to end.', 'open_jobs': 12,
        'skills_have': ['Flutter'], 'skills_to_learn': ['Testing', 'CI/CD']},
      {'title': 'Mobile Team Lead', 'when': null, 'why': null, 'open_jobs': 0,
        'skills_have': [], 'skills_to_learn': ['Mentoring']},
    ],
    'courses': [], 'courses_coming_soon': true,
  },
  {
    'type': 'daily_brief', 'date': '2026-11-14',
    'items': [
      {'kind': 'held', 'title': '2 jobs wait for your answers', 'url': '/jobseeker/assistant'},
      {'kind': 'interview', 'title': 'Interview with Nidus Lab tomorrow',
        'detail': '10:00 AM · Google Meet', 'ask': 'Help me prepare for Nidus Lab',
        'url': '/jobseeker/interview-invitations'},
      {'kind': 'updates', 'title': '3 updates', 'lines': ['Shortlisted at Acme', 'Viewed by UNA Mart']},
      {'kind': 'something_new', 'title': 'From a newer server'},
    ],
  },
  {
    'type': 'verification', 'status': 'needs_changes', 'status_label': 'Needs changes',
    'verified': false, 'admin_message': 'Please upload a clearer photo of your ID.',
    'documents': [
      {'doc_type': 'nid', 'label': 'National ID', 'required': true, 'multiple': false,
        'files': [{'id': 1, 'status': 'rejected', 'uploaded': true}]},
      {'doc_type': 'cert', 'label': 'Certificates', 'required': false, 'multiple': true, 'files': []},
    ],
    'url': '/jobseeker/verification',
  },
];

void main() {
  test('every new card type parses (bad ones are skipped)', () {
    final parsed = [for (final c in cards) AssistantCard.fromJson(c)];
    expect(parsed.whereType<AssistantCard>(), hasLength(cards.length));
    final compare = parsed.whereType<AssistantJobCompareCard>().single;
    expect(compare.jobs.first.salaryMin, 60000); // "60000" string → number
    expect(compare.jobs.last.risk?.high, isFalse);
    expect(compare.jobs.first.reply?.label, 'Replies in ~3 days');
    expect(parsed.whereType<AssistantMemoryCard>().last.forgot, isTrue);
    final ver = parsed.whereType<AssistantVerificationCard>().single;
    expect(ver.documents.first.uploaded.single.status, 'rejected');
    expect(ver.documents.last.multiple, isTrue);
    expect(ver.documents.last.uploaded, isEmpty);
    expect(ver.eligible, isTrue); // no flag = not nagged about the profile
    expect(AssistantCard.fromJson({'type': 'job_compare', 'jobs': []}), isNull);
    // A job in a jobs card can carry the scam shield.
    final item = AssistantJobItem.fromJson({
      'job_id': 1, 'title': 'X', 'company': 'Y',
      'risk': {'level': 'high', 'reasons': ['Fee']},
      'reply': {'label': 'Rarely replies', 'tone': 'low'},
    });
    expect(item.risk?.high, isTrue);
    expect(item.reply?.tone, 'low');
    expect(AssistantJobItem.fromJson({'risk': {'level': 'none'}}).risk, isNull);
  });

  testWidgets('all new cards fit a 360px phone at text 1.3', (t) async {
    t.view.physicalSize = const Size(360, 9000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final message = AssistantMessage.fromJson({
      'id': 9, 'role': 'assistant', 'content': '', 'cards': cards, 'steps': [],
    });
    await t.pumpWidget(ProviderScope(
      child: MaterialApp(
        theme: buildAppTheme(),
        home: MediaQuery.withClampedTextScaling(
          minScaleFactor: 1.3,
          maxScaleFactor: 1.3,
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: AssistantCards(
                message: message,
                thread: [message],
                onSend: (_) {},
                sending: false,
              ),
            ),
          ),
        ),
      ),
    ));
    await t.pump();
    expect(t.takeException(), isNull);
    for (final text in [
      'Your CVs',
      'Make primary',
      'Side by side',
      'This job looks like a scam',
      'Remembered: ',
      'Jobs that fit you better',
      'Pay for Flutter Developer',
      'Path to Mobile Team Lead',
      'Your daily brief',
      'Prepare with me',
      'Verification badge',
    ]) {
      expect(find.textContaining(text, findRichText: true), findsWidgets,
          reason: text);
    }
  });
}
