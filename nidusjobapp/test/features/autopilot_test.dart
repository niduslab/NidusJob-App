import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/const/app_theme.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/assistant_format.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/assistant_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/autopilot_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/assistant_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/autopilot_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/assistant_activity_view.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/assistant_cards.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/autopilot_view.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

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

/// The rule as `GET /assistant/auto-apply/` sends it.
final rule = {
  'enabled': true,
  'available': true,
  'min_match': 72,
  'with_cover_letter': true,
  'cv': 'Main CV — Flutter developer',
  'cv_follows_primary': true,
  'titles': ['Flutter developer', 'Mobile engineer', 'Android developer'],
  'categories': [{'slug': 'it_software', 'name': 'IT Software'}],
  'daily_limit': 10,
  'applied_today': 3,
  'paused_reason': '',
  'own_daily_limit': 10,
  'max_daily_limit': 20,
  'active_until': '2026-11-30T23:59:00Z',
  'plan_applications_left': 41,
  'plan_application_limit': 60,
  'snoozed_until': null,
  'last_run_at': '2026-11-14T09:10:00Z',
  'recent': [
    {'job_id': 11, 'title': 'Senior Flutter Developer', 'company': 'Nidus Lab',
      'status': 'applied', 'reason': '', 'detail': '', 'match': 86,
      'application_id': 3, 'source': 'rule', 'at': '2026-11-14T09:10:00Z', 'url': '/jobs/a-11'},
    {'job_id': 12, 'title': 'Mobile Engineer', 'company': 'UNA Mart',
      'status': 'skipped', 'reason': 'screening', 'detail': '', 'match': 75,
      'source': 'rule', 'at': '2026-11-14T09:10:00Z', 'url': '/jobs/b-12'},
  ],
};

final heldJob = {
  'hold_id': 7, 'job_id': 12, 'title': 'Mobile Engineer', 'company': 'UNA Mart',
  'url': '/jobs/b-12', 'match': 75, 'deadline': '2026-11-20', 'held_at': '2026-11-14T09:00:00Z',
  'questions': [
    {'id': 1, 'text': 'Years of Flutter experience?', 'type': 'text', 'options': [], 'required': true},
    {'id': 2, 'text': 'Can you start this month?', 'type': 'multiple_choice', 'options': ['Yes', 'No'], 'required': true},
    {'id': 3, 'text': 'Which do you use?', 'type': 'checkbox', 'options': ['Riverpod', 'Bloc'], 'required': false},
  ],
};

final proposal = {
  'type': 'autopilot_confirm',
  'action_id': 40,
  'summary': 'Turn on autopilot',
  'preview': {...rule, 'enabled': false, 'recent': []},
  'checks': ['Your profile is 64% complete — some employers may skip it.'],
  'options': {
    'cvs': [{'id': 1, 'name': 'Main CV', 'primary': true}, {'id': 2, 'name': 'Sales CV', 'primary': false}],
    'suggested_titles': ['Flutter developer'],
    'max_daily_limit': 20,
  },
};

void main() {
  group('models', () {
    test('rule, proposal and held jobs parse', () {
      final s = AutoApplyData.fromJson(rule);
      expect(s.enabled, isTrue);
      expect(s.focus, ['Flutter developer', 'Mobile engineer', 'Android developer', 'IT Software']);
      expect(s.hasFocus && s.hasCv, isTrue);
      expect(s.planApplicationsLeft, 41);
      expect(s.recent.last.reason, 'screening');
      // An older payload without focus / CV fields hides those sections.
      final old = AutoApplyData.fromJson({'enabled': false, 'min_match': 60});
      expect(old.hasFocus || old.hasCv, isFalse);
      expect(old.maxDailyLimit, isNull); // no pace editor

      final cards = [
        AssistantCard.fromJson({'type': 'auto_apply', ...rule}),
        AssistantCard.fromJson(proposal),
        AssistantCard.fromJson({'type': 'screening_hold', 'items': [heldJob]}),
        AssistantCard.fromJson({'type': 'screening_hold', 'items': []}),
      ];
      expect(cards[0], isA<AssistantAutoApplyCard>());
      final p = (cards[1] as AssistantAutopilotConfirmCard).proposal;
      expect(p.options!.cvs.length, 2);
      expect(p.checks.single, contains('64%'));
      final held = (cards[2] as AssistantScreeningHoldCard).items.single;
      expect(held.questions.map((q) => q.type), ['text', 'multiple_choice', 'checkbox']);
      expect(cards[3], isNull);
    });

    test('notification links open the right Nijo screen', () {
      expect(assistantPathForLink('/jobseeker/assistant?c=12'), '/assistant?c=12');
      expect(assistantPathForLink('/jobseeker/assistant/activity'), '/assistant/activity');
      expect(assistantPathForLink('https://evil.example/x'), '/assistant');
      expect(assistantPathForLink(null), '/assistant');
    });
  });

  group('requests', () {
    ProviderContainer container(_FakeApi api) {
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
        ..httpClientAdapter = api;
      final c = ProviderContainer(overrides: [dioProvider.overrideWithValue(dio)]);
      addTearDown(c.dispose);
      return c;
    }

    test('pace, pause and stop send one change each', () async {
      final api = _FakeApi({
        'GET /assistant/auto-apply/': (200, _ok(rule)),
        'PATCH /assistant/auto-apply/': (200, _ok({...rule, 'enabled': false})),
      });
      final c = container(api);
      final sub = c.listen(autoApplyProvider, (_, _) {});
      addTearDown(sub.close);
      await c.read(autoApplyProvider.future);
      final n = c.read(autoApplyProvider.notifier);

      expect(await n.setPace(dailyLimit: 0, runForDays: 7), isNull);
      expect(api.sent['PATCH /assistant/auto-apply/'], {'daily_limit': 0, 'run_for_days': 7});
      await n.setPace(dailyLimit: 5);
      expect(api.sent['PATCH /assistant/auto-apply/'], {'daily_limit': 5});
      await n.pauseToday(true);
      expect(api.sent['PATCH /assistant/auto-apply/'], {'pause_today': true});
      await n.stop();
      expect(api.sent['PATCH /assistant/auto-apply/'], {'enabled': false});
      expect(c.read(autoApplyProvider).value!.enabled, isFalse);
    });

    test('held job: answers posted; applied job leaves the list', () async {
      final api = _FakeApi({
        'GET /assistant/held/': (200, _ok({'count': 1, 'conversation_id': 9, 'items': [heldJob]})),
        'GET /assistant/auto-apply/': (200, _ok(rule)),
        'POST /assistant/held/7/answer/': (200, _ok({
          'job_id': 12, 'title': 'Mobile Engineer', 'company': 'UNA Mart',
          'match': 75, 'url': '/jobs/b-12', 'application_id': 4, 'cv': 'Main CV',
          'cover_letter': 'ai',
        })),
      });
      final c = container(api);
      final sub = c.listen(heldJobsProvider, (_, _) {});
      addTearDown(sub.close);
      await c.read(heldJobsProvider.future);
      final r = await c.read(heldJobsProvider.notifier).answer(7, [
        (questionId: 1, answer: '3 years'),
        (questionId: 2, answer: 'Yes'),
        (questionId: 3, answer: ['Riverpod']),
      ]);
      expect(r.error, isNull);
      expect(r.applied!.applicationId, 4);
      expect(api.sent['POST /assistant/held/7/answer/'], {
        'answers': [
          {'question_id': 1, 'answer': '3 years'},
          {'question_id': 2, 'answer': 'Yes'},
          {'question_id': 3, 'answer': ['Riverpod']},
        ],
      });
      expect(c.read(heldJobsProvider).value!.items, isEmpty);
    });

    test('proposal change goes to the proposal endpoint', () async {
      final api = _FakeApi({
        'PATCH /assistant/auto-apply/proposal/40/': (200, _ok({
          'action_id': 40, 'summary': 'Turn on autopilot',
          'preview': {...rule, 'enabled': false, 'min_match': 80},
          'checks': [],
        })),
      });
      final c = container(api);
      final r = await c.read(assistantRepositoryProvider).updateProposal(40, {'min_match': 80});
      expect(r.getRight().toNullable()!.preview.minMatch, 80);
      expect(api.sent['PATCH /assistant/auto-apply/proposal/40/'], {'min_match': 80});
    });
  });

  group('screens', () {
    Future<_FakeApi> pump(WidgetTester t, Widget home, Map<String, (int, Object)> routes) async {
      t.view.physicalSize = const Size(360, 2400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final api = _FakeApi(routes);
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))..httpClientAdapter = api;
      await t.pumpWidget(ProviderScope(
        overrides: [dioProvider.overrideWithValue(dio)],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: MediaQuery.withClampedTextScaling(
            minScaleFactor: 1.3, maxScaleFactor: 1.3, child: home),
        ),
      ));
      await t.pumpAndSettle();
      return api;
    }

    testWidgets('Autopilot screen: rule, held job, lately', (t) async {
      await pump(t, const AutopilotView(), {
        'GET /assistant/auto-apply/': (200, _ok(rule)),
        'GET /assistant/held/': (200, _ok({'count': 1, 'conversation_id': 9, 'items': [heldJob]})),
      });
      expect(t.takeException(), isNull);
      expect(find.text('72%'), findsOneWidget);
      expect(find.text('Pause for today'), findsOneWidget);
      expect(find.text('Stop autopilot'), findsOneWidget);
      expect(find.text('Waiting for your answers'), findsOneWidget);
      expect(find.textContaining('Years of Flutter experience?', findRichText: true),
          findsOneWidget);
      expect(find.text('Lately'), findsOneWidget);
      // Apply stays off until the required answers are in.
      final apply = find.widgetWithText(FilledButton, 'Apply with these answers');
      expect(t.widget<FilledButton>(apply).onPressed, isNull);
      await t.ensureVisible(find.byType(TextField).first);
      await t.enterText(find.byType(TextField).first, '3 years');
      await t.ensureVisible(find.text('Yes'));
      await t.tap(find.text('Yes'));
      await t.pump();
      expect(t.widget<FilledButton>(apply).onPressed, isNotNull);
    });

    testWidgets('turn-on card: button unlocks after the checkbox', (t) async {
      final m = AssistantMessage.fromJson({
        'id': 1, 'role': 'assistant', 'content': '', 'steps': [], 'cards': [proposal],
      });
      await pump(
        t,
        Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: AssistantCards(message: m, thread: [m], onSend: (_) {}, sending: false),
          ),
        ),
        {},
      );
      expect(t.takeException(), isNull);
      expect(find.text('TURN ON AUTOPILOT?'), findsOneWidget);
      final turnOn = find.widgetWithText(FilledButton, 'Turn on autopilot');
      expect(t.widget<FilledButton>(turnOn).onPressed, isNull);
      await t.ensureVisible(find.byType(Checkbox));
      await t.pumpAndSettle();
      await t.tap(find.byType(Checkbox));
      await t.pump();
      expect(t.widget<FilledButton>(turnOn).onPressed, isNotNull);
    });

    testWidgets('Activity: counts, groups, filters', (t) async {
      final api = await pump(t, const AssistantActivityView(), {
        'GET /assistant/activity/': (200, {
          'success': true,
          'data': [
            {'id': 1, 'tool': 'apply_to_job', 'status': 'done', 'source': 'rule',
              'summary': 'Applied to Senior Flutter Developer', 'job_id': 11,
              'application_id': 3, 'created_at': DateTime.now().toIso8601String()},
            {'id': 2, 'tool': 'apply_to_job', 'status': 'pending', 'source': 'chat',
              'summary': 'Apply to 2 jobs', 'conversation_id': 9,
              'created_at': DateTime.now().toIso8601String()},
            {'id': 3, 'tool': 'update_profile', 'status': 'failed', 'source': 'chat',
              'summary': 'Update headline', 'error': 'Headline too long',
              'created_at': '2026-11-01T10:00:00Z'},
          ],
          'pagination': {'page': 1, 'total_pages': 1, 'counts': {
            'total': 3, 'done': 1, 'failed': 1, 'pending': 1, 'cancelled': 0, 'chat': 2, 'rule': 1}},
        }),
      });
      expect(t.takeException(), isNull);
      expect(find.text('TODAY'), findsOneWidget);
      expect(find.text('Open chat'), findsOneWidget);
      expect(find.text('Headline too long'), findsOneWidget);
      await t.tap(find.text('Autopilot').first);
      await t.pumpAndSettle();
      expect(api.sent.keys, contains('GET /assistant/activity/'));
    });
  });
}
