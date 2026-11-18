import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/const/app_theme.dart';
import 'package:nidusjob_mobile/src/features/applications/view/applied_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/assistant_format.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/assistant_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_mood.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/assistant_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/assistant_activity_view.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/assistant_view.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_commands.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/mock_interview_view.dart';
import 'package:nidusjob_mobile/src/features/companies/view/companies_view.dart';
import 'package:nidusjob_mobile/src/features/companies/view/following_companies_view.dart';
import 'package:nidusjob_mobile/src/features/companies/view/saved_companies_view.dart';
import 'package:nidusjob_mobile/src/features/external_jobs/view/external_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/feed/view/feed_view.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/view/interview_invitations_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/all_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/recommended_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/notifications/view/notifications_list_view.dart';
import 'package:nidusjob_mobile/src/features/profile/view/profile_view.dart';
import 'package:nidusjob_mobile/src/features/referrals/view/refer_earn_view.dart';
import 'package:nidusjob_mobile/src/features/resume/view/resume_view.dart';
import 'package:nidusjob_mobile/src/features/saved_jobs/view/saved_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/plans_view.dart';
import 'package:nidusjob_mobile/src/features/support/view/support_view.dart';
import 'package:nidusjob_mobile/src/features/verification/view/verification_view.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

/// Answers by method + path; records what was sent.
class _FakeApi implements HttpClientAdapter {
  final Map<String, (int, Object)> routes;
  final sent = <String, Object?>{};
  _FakeApi(this.routes);

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body,
      Future<void>? cancel) async {
    final key = '${o.method} ${o.path}';
    sent[key] = o.data;
    final (status, json) = routes[key] ?? (404, {'detail': 'Not found'});
    return ResponseBody.fromString(jsonEncode(json), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _ok(Object data) => {'success': true, 'data': data};

final _access = {
  'allowed': true,
  'code': '',
  'message': '',
  'plan': 'Premium (Monthly)',
  'access_source': 'plan',
  'limit_period': 'day',
  'message_limit': 20,
  'messages_used': 3,
  'plan_messages_left': 17,
  'credits': 0,
  'messages_left': 17,
  'auto_apply_available': true,
  'auto_apply_min_match': 70,
};

Map<String, dynamic> _msg(int id, String role, String content,
        {List<Object> cards = const [], List<Object> steps = const []}) =>
    {
      'id': id,
      'role': role,
      'content': content,
      'cards': cards,
      'is_error': false,
      'steps': steps,
      'created_at': '2026-11-10T10:00:00Z',
    };

final _jobsCard = {
  'type': 'jobs',
  'title': 'Jobs that match you',
  'items': [
    {
      'job_id': 11,
      'title': 'Senior Flutter Developer with a fairly long title',
      'company': 'Nidus Lab',
      'location': 'Dhaka',
      'posted': '2026-11-01',
      'external': false,
      'applied': false,
      'url': '/jobs/senior-flutter-developer',
      'match': 86,
    },
    {
      'job_id': 12,
      'title': 'Sales Executive',
      'company': 'UNA Mart',
      'location': null,
      'posted': null,
      'external': true,
      'applied': false,
      'url': '/jobs/sales-executive',
      'match': 55,
    },
  ],
};

void main() {
  group('reply text', () {
    test('paragraphs, bullets, headings, bold and italic', () {
      final blocks = parseAssistantText(
          '# Top matches\nHere are **3 jobs** for _you_.\nSecond line\n\n- one\n* two\n\nunder_review stays');
      expect(blocks, hasLength(4));
      expect((blocks[0] as HeadingBlock).text.single.text, 'Top matches');
      final p = blocks[1] as ParagraphBlock;
      expect(p.lines, hasLength(2));
      expect(p.lines.first, [
        const TextSegment('Here are '),
        const TextSegment('3 jobs', bold: true),
        const TextSegment(' for '),
        const TextSegment('you', italic: true),
        const TextSegment('.'),
      ]);
      expect((blocks[2] as ListBlock).items, hasLength(2));
      // "under_review" is a word, not italic; "2 * 3" isn't either.
      expect((blocks[3] as ParagraphBlock).lines.single.single.text,
          'under_review stays');
      expect(parseInline('2 * 3 = 6').single.text, '2 * 3 = 6');
    });

    test('pipe tables with a header rule', () {
      final blocks = parseAssistantText(
          '| Job | Match |\n|---|---:|\n| Flutter | 86% |\n| Sales \\| Retail | 55% |');
      final t = blocks.single as TableBlock;
      expect(t.header!.map((c) => c.single.text), ['Job', 'Match']);
      expect(t.rows, hasLength(2));
      expect(t.rows[1].first.single.text, 'Sales | Retail');
    });

    test('inline code and the bits of HTML the model writes', () {
      expect(parseInline('Open `nidusjob.com/jobs` now'), [
        const TextSegment('Open '),
        const TextSegment('nidusjob.com/jobs', code: true),
        const TextSegment(' now'),
      ]);
      // <br> = line break; <b>/<strong> = bold; <i>/<em> = italic; others dropped.
      expect(parseInline('Dhaka<br>Remote'), [
        const TextSegment('Dhaka'),
        const TextSegment('\n', br: true),
        const TextSegment('Remote'),
      ]);
      expect(parseInline('A <b>strong</b> and <em>soft</em> <span class="x">fit</span>'), [
        const TextSegment('A '),
        const TextSegment('strong', bold: true),
        const TextSegment(' and '),
        const TextSegment('soft', italic: true),
        const TextSegment('  fit '),
      ]);
      final t = parseAssistantText(
              '| Job | Where |\n|---|---|\n| Flutter | Dhaka<br/>Remote |')
          .single as TableBlock;
      expect(t.rows.single[1].map((s) => s.br), [false, true, false]);
      expect(plainText('<b>Hi</b><br>`there` &amp; you'), 'Hi\nthere & you');
    });

    test('copy strips the markers', () {
      expect(plainText('## Hi\n**Bold** and _it_'), 'Hi\nBold and it');
    });
  });

  group('card links', () {
    test('jobs, app screens, own site, browser, unsafe', () {
      expect(resolveAssistantLink('/jobs/senior-flutter'),
          isA<JobLinkTarget>().having((t) => t.slugOrId, 'slug', 'senior-flutter'));
      expect(resolveAssistantLink('', jobId: 42),
          isA<JobLinkTarget>().having((t) => t.slugOrId, 'id', '42'));
      expect(resolveAssistantLink('/jobseeker/resume'),
          isA<RouteLinkTarget>().having((t) => t.path, 'path', '/resumes'));
      expect(resolveAssistantLink('https://www.nidusjob.com/jobseeker/my-profile/'),
          isA<RouteLinkTarget>().having((t) => t.path, 'path', '/profile'));
      expect(resolveAssistantLink('/jobseeker/applied-jobs/9/tracker'),
          isA<RouteLinkTarget>()
              .having((t) => t.path, 'path', '/applications/9/tracker'));
      expect(resolveAssistantLink('/career-college'),
          isA<ExternalLinkTarget>().having(
              (t) => '${t.uri}', 'uri', 'https://nidusjob.com/career-college'));
      expect(resolveAssistantLink('mailto:hr@acme.com'), isA<ExternalLinkTarget>());
      expect(resolveAssistantLink('javascript:alert(1)'), isNull);
      expect(resolveAssistantLink('//evil.com/x'), isNull);
    });

    test('every mapped web path points at a real app route', () {
      final appRoutes = {
        AppliedJobsView.routePath, ProfileView.routePath, ResumeView.routePath,
        VerificationView.routePath, ReferEarnView.routePath,
        InterviewInvitationsView.routePath, SavedJobsView.routePath,
        RecommendedJobsView.routePath, ExternalJobsView.routePath,
        SavedCompaniesView.routePath, FollowingCompaniesView.routePath,
        NotificationsListView.routePath, SupportView.routePath,
        FeedView.routePath, AssistantView.routePath, PlansView.routePath,
        AllJobsView.routePath, CompaniesView.routePath,
        AssistantActivityView.routePath, MockInterviewView.routePath,
      };
      for (final path in webToAppRoutes.values) {
        expect(appRoutes, contains(path), reason: path);
      }
    });
  });

  group('access', () {
    test('messages left label per source', () {
      expect(AssistantAccess.fromJson(_access).allowanceLabel,
          '17 messages left today');
      expect(
          AssistantAccess.fromJson({..._access, 'credits': 20, 'messages_left': 37})
              .allowanceLabel,
          '17 left today + 20 credits');
      expect(
          AssistantAccess.fromJson({
            ..._access,
            'access_source': 'credits',
            'message_limit': 0,
            'plan_messages_left': 0,
            'credits': 1,
            'messages_left': 1,
          }).allowanceLabel,
          '1 message credit left');
      expect(AssistantAccess.fromJson({..._access, 'message_limit': null})
          .allowanceLabel, isNull); // no limit
      final out = AssistantAccess.fromJson(
          {..._access, 'plan_messages_left': 0, 'messages_left': 0});
      expect(out.outOfMessages, isTrue);
    });

    test('older backends: daily numbers only', () {
      final a = AssistantAccess.fromJson({
        'allowed': true,
        'daily_message_limit': 10,
        'messages_today': 4,
      });
      expect(a.allowanceLabel, '6 messages left today');
    });

    test('hidden / upgrade codes', () {
      expect(AssistantAccess.fromJson({'allowed': false, 'code': 'disabled'}).hidden,
          isTrue);
      expect(
          AssistantAccess.fromJson({'allowed': false, 'code': 'upgrade_required'})
              .canUpgrade,
          isTrue);
    });
  });

  test('unknown card types are skipped, confirm outcome read from the thread',
      () {
    final m = AssistantMessage.fromJson(_msg(1, 'assistant', 'Hi', cards: [
      {'type': 'from_the_future', 'x': 1},
      {'type': 'confirm', 'action_id': 5, 'summary': 'Apply to Flutter Dev', 'tool': 'apply'},
    ]));
    expect(m.cards.single, isA<AssistantConfirmCard>());
    final thread = [m, AssistantMessage.fromJson(
        _msg(2, 'assistant', 'Done: Apply to Flutter Dev.'))];
    expect(decisionFromThread(thread, 'Apply to Flutter Dev'), 'done');
    expect(followUpsFor([AssistantCard.fromJson(_jobsCard)!]).first,
        'Apply to all of these');
  });

  test("Nijo mood: the answer first, then the user's words", () {
    AssistantMessage answer({bool applied = false}) =>
        AssistantMessage.fromJson(_msg(1, 'assistant', 'ok', cards: [
          if (applied)
            {'type': 'apply_result', 'applied': [{'job_id': 1, 'title': 'A', 'company': 'B'}], 'skipped': []},
        ]));
    expect(moodForAnswer(answer(), 'Find jobs'), NijoMood.idle);
    expect(moodForAnswer(answer(applied: true), 'Apply'), NijoMood.celebrate);
    expect(moodForAnswer(answer(applied: true), "I'm so tired of this"),
        NijoMood.empathetic);
    expect(moodForAnswer(answer(), 'thanks a lot!'), NijoMood.happy);
    expect(moodForAnswer(answer(), 'mon kharap'), NijoMood.empathetic);
    expect(moodForAnswer(answer(), 'ধন্যবাদ'), NijoMood.happy);
    expect(moodForAnswer(answer(), 'this is not working'), NijoMood.concerned);
    expect(
        moodForAnswer(
            AssistantMessage.fromJson({..._msg(1, 'assistant', 'x'), 'is_error': true}),
            'thanks'),
        NijoMood.concerned);
  });

  group('chat', () {
    ProviderContainer container(_FakeApi api) {
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
        ..httpClientAdapter = api;
      final c = ProviderContainer(overrides: [dioProvider.overrideWithValue(dio)]);
      addTearDown(c.dispose);
      return c;
    }

    test('send: new chat gets its id; reply appended; 429 is not retryable',
        () async {
      final api = _FakeApi({
        'GET /assistant/access/': (200, _ok(_access)),
        'POST /assistant/chat/': (200, _ok({
          'conversation': {'id': 77, 'title': 'Matching jobs'},
          'messages': [
            _msg(1, 'user', 'Find jobs that match me'),
            _msg(2, 'assistant', 'Here you go', cards: [_jobsCard]),
          ],
        })),
      });
      final c = container(api);
      final sub = c.listen(assistantChatProvider, (_, _) {});
      addTearDown(sub.close);
      final chat = c.read(assistantChatProvider.notifier);

      await chat.send('Find jobs that match me');
      var s = c.read(assistantChatProvider);
      expect(s.conversationId, 77);
      expect(s.title, 'Matching jobs');
      expect(s.messages, hasLength(2));
      expect(s.pending, isNull);
      expect(api.sent['POST /assistant/chat/'], {'message': 'Find jobs that match me'});

      api.routes['POST /assistant/chat/'] =
          (429, {'detail': "You've used today's messages."});
      await chat.send('And more');
      s = c.read(assistantChatProvider);
      expect(api.sent['POST /assistant/chat/'],
          {'message': 'And more', 'conversation_id': 77});
      expect(s.pending?.error, "You've used today's messages.");
      expect(s.pending?.retryable, isFalse);
      expect(s.messages, hasLength(2));
    });

    test('decide: 409 still settles the card with the server status', () async {
      final api = _FakeApi({
        'POST /assistant/actions/5/confirm/': (409, {
          'detail': 'Already decided',
          '_legacy': {'data': {'status': 'cancelled'}},
        }),
      });
      final c = container(api);
      final sub = c.listen(assistantChatProvider, (_, _) {});
      addTearDown(sub.close);
      final error =
          await c.read(assistantChatProvider.notifier).decide(5, confirm: true);
      expect(error, isNull);
      expect(c.read(assistantChatProvider).decisions[5], 'cancelled');
    });
  });

  group('screen', () {
    Future<_FakeApi> pump(WidgetTester t,
        {Map<String, (int, Object)>? extra, bool openChat = true}) async {
      t.view.physicalSize = const Size(360, 780);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final api = _FakeApi({
        'GET /assistant/access/': (200, _ok(_access)),
        ...?extra,
      });
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
        ..httpClientAdapter = api;
      await t.pumpWidget(ProviderScope(
        overrides: [dioProvider.overrideWithValue(dio)],
        child: MaterialApp(
          theme: buildAppTheme(),
          // Reduce motion: Nijo holds still (else he never settles).
          home: Builder(
            builder: (ctx) => MediaQuery(
              data: MediaQuery.of(ctx).copyWith(disableAnimations: true),
              child: MediaQuery.withClampedTextScaling(
                minScaleFactor: 1.3,
                maxScaleFactor: 1.3,
                child: AssistantView(
                    conversationId: extra == null || !openChat ? null : 77),
              ),
            ),
          ),
        ),
      ));
      await t.pumpAndSettle();
      return api;
    }

    testWidgets('welcome fits a 360px phone at text 1.3', (t) async {
      await pump(t);
      expect(t.takeException(), isNull);
      expect(find.text('Find jobs that match me'), findsOneWidget);
      expect(find.text('Every match at 70%+ in one go'), findsOneWidget);
      expect(find.text('17 messages left today'), findsOneWidget);
    });

    testWidgets('welcome: web tiles, rolling "I can", chips, tips', (t) async {
      await pump(t, extra: {
        'GET /assistant/auto-apply/': (200, _ok({'enabled': false, 'available': true, 'min_match': 70})),
      }, openChat: false);
      for (final title in [
        'Find jobs that match me',
        'Apply to the jobs that match me',
        'Keep applying to new matching jobs',
        "What's missing from my profile?",
        'How are my applications going?',
        'Any interview invitations?',
      ]) {
        await t.scrollUntilVisible(find.text(title), 200,
            scrollable: find.byType(Scrollable).first);
        expect(find.text(title), findsOneWidget, reason: title);
      }
      await t.scrollUntilVisible(find.textContaining('can make mistakes'), 200,
          scrollable: find.byType(Scrollable).first);
      expect(find.textContaining('can make mistakes'), findsOneWidget);
      await t.scrollUntilVisible(find.text('Autopilot off'), -200,
          scrollable: find.byType(Scrollable).first);
      expect(find.text('Autopilot off'), findsOneWidget);
      await t.scrollUntilVisible(
          find.text('Nijo · here to help with your job search'), -200,
          scrollable: find.byType(Scrollable).first);
      expect(find.text('Nijo · here to help with your job search'), findsOneWidget);
      expect(find.text('Attach CV'), findsOneWidget);
      expect(find.text('Commands'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('"/" opens the commands; a pick fills the box, sends nothing',
        (t) async {
      final api = await pump(t);
      await t.enterText(find.byType(TextField), '/');
      await t.pump();
      expect(find.text('/find'), findsOneWidget);
      expect(find.text('/apply'), findsOneWidget);
      // Send is off while the menu is open.
      await t.tap(find.byTooltip('Send'));
      await t.pump();
      expect(api.sent.containsKey('POST /assistant/chat/'), isFalse);
      await t.enterText(find.byType(TextField), '/sal');
      await t.pump();
      expect(find.text('/salary'), findsOneWidget);
      expect(find.text('/find'), findsNothing);
      await t.tap(find.text('/salary'));
      await t.pump();
      final field = t.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, 'What should I ask for as a ');
      expect(find.text('/salary'), findsNothing); // menu closed (has a space)
      expect(api.sent.containsKey('POST /assistant/chat/'), isFalse);
    });

    testWidgets('Commands button opens and closes the menu', (t) async {
      await pump(t);
      await t.tap(find.text('Commands'));
      await t.pump();
      expect(find.text('/find'), findsOneWidget);
      await t.tap(find.text('Commands'));
      await t.pump();
      expect(find.text('/find'), findsNothing);
    });

    test('matchSlash: bare "/" lists all, words filter, a space closes it',
        () {
      expect(matchSlash('/'), hasLength(slashCommands.length));
      // Title matches count too ("Fix my CV for me"), as on the web.
      expect(matchSlash('/cv')!.map((c) => c.key), ['cv', 'fixcv']);
      expect(matchSlash('/inter')!.map((c) => c.key), ['interviews', 'mock']);
      expect(matchSlash('/find me'), isNull);
      expect(matchSlash('hello'), isNull);
      expect(matchSlash('/zzz'), isNull);
    });

    testWidgets('a saved chat with cards fits at text 1.3', (t) async {
      await pump(t, extra: {
        'GET /assistant/conversations/77/': (200, _ok({
          'id': 77,
          'title': 'Matching jobs',
          'messages': [
            _msg(1, 'user', 'Find jobs that match me'),
            _msg(2, 'assistant', 'I found **2 jobs**:\n- one\n- two',
                cards: [
                  _jobsCard,
                  {'type': 'confirm', 'action_id': 5, 'summary': 'Apply to 2 jobs', 'tool': 'apply'},
                  {
                    'type': 'apply_result',
                    'applied': [
                      {'job_id': 11, 'title': 'Senior Flutter Developer', 'company': 'Nidus Lab',
                        'match': 86, 'url': '/jobs/x', 'application_id': 3,
                        'cv': 'Main CV', 'cover_letter': 'ai'},
                    ],
                    'skipped': [
                      {'job_id': 12, 'title': 'Sales Executive', 'company': 'UNA Mart',
                        'reason': 'screening'},
                    ],
                    'stopped': 'quota',
                  },
                  {'type': 'profile_completion', 'percent': 64, 'url': '/jobseeker/my-profile'},
                  {'type': 'link', 'url': '/jobseeker/resume', 'label': 'Open your CVs'},
                ],
                steps: [
                  {'name': 'search_jobs', 'label': 'Searching jobs', 'ok': true, 'ms': 900},
                ]),
          ],
        })),
      });
      expect(t.takeException(), isNull);
      expect(find.text('Matching jobs'), findsOneWidget);
      expect(find.text('NEEDS YOUR OK'), findsOneWidget);
      // The cards sit below the fold: scroll through them all.
      final list = find.byType(Scrollable).first;
      await t.scrollUntilVisible(find.text('Open your CVs'), 300,
          scrollable: list);
      expect(t.takeException(), isNull);
      expect(find.text('Help me answer'), findsOneWidget);
      expect(find.text('What I did · 1 step'), findsOneWidget);
      expect(find.text('Apply to all of these'), findsOneWidget);
    });
  });
}
