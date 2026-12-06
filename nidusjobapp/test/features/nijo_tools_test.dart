import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/const/app_theme.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_extras_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/assistant_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/assistant_view.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/mock_interview_view.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_tools.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

class _Api implements HttpClientAdapter {
  final Map<String, (int, Object)> routes;
  final sent = <String, (Object?, Map<String, dynamic>)>{};
  _Api(this.routes);

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body,
      Future<void>? cancel) async {
    final key = '${o.method} ${o.path}';
    sent[key] = (o.data, o.queryParameters);
    final (status, json) = routes[key] ?? (404, {'detail': 'Not found'});
    return ResponseBody.fromString(jsonEncode(json), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _ok(Object data) => {'success': true, 'data': data};

Map<String, Object?> _msg(int id, String role, String content,
        {String? feedback, bool pinned = false}) =>
    {
      'id': id, 'role': role, 'content': content, 'cards': [], 'is_error': false,
      'steps': [], 'created_at': '2026-11-14T10:00:00Z',
      'feedback': feedback, 'pinned': pinned,
    };

const _access = {'allowed': true, 'message_limit': null, 'auto_apply_available': true};

final _chat = {
  'id': 77, 'title': 'Matching jobs',
  'messages': [_msg(1, 'user', 'Find jobs'), _msg(2, 'assistant', 'Here are 2 jobs.')],
};

final _memories = {
  'available': true, 'max': 40,
  'items': [
    {'id': 1, 'kind': 'preference', 'text': 'Only remote jobs', 'company': null,
      'source': 'chat', 'created_at': '2026-11-10T10:00:00Z'},
    {'id': 2, 'kind': 'avoid_company', 'text': 'Never apply to UNA Mart', 'company': 'UNA Mart',
      'source': 'page', 'created_at': '2026-11-12T10:00:00Z'},
  ],
};

ProviderContainer _container(_Api api) {
  final dio = Dio(BaseOptions(baseUrl: 'https://x.test'))..httpClientAdapter = api;
  final c = ProviderContainer(overrides: [dioProvider.overrideWithValue(dio)]);
  addTearDown(c.dispose);
  return c;
}

Future<void> _pump(WidgetTester t, Widget home, _Api api) async {
  t.view.physicalSize = const Size(360, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final dio = Dio(BaseOptions(baseUrl: 'https://x.test'))..httpClientAdapter = api;
  await t.pumpWidget(ProviderScope(
    overrides: [dioProvider.overrideWithValue(dio)],
    child: MaterialApp(
      theme: buildAppTheme(),
      home: Builder(
        builder: (ctx) => MediaQuery(
          data: MediaQuery.of(ctx).copyWith(disableAnimations: true),
          child: MediaQuery.withClampedTextScaling(
              minScaleFactor: 1.3, maxScaleFactor: 1.3, child: home),
        ),
      ),
    ),
  ));
  await t.pumpAndSettle();
}

void main() {
  test('models parse', () {
    final m = NijoMemories.fromJson(_memories);
    expect(m.items.last.avoidCompany, isTrue);
    expect(BriefState.fromJson({'available': true, 'enabled': true, 'hour': 8}).hour, 8);
    expect(hourLabel(0), '12 AM');
    expect(hourLabel(13), '1 PM');
    expect(InterviewDay.fromJson(null), isNull);
    final p = PracticeSet.fromJson({
      'job': {'id': 11, 'title': 'Flutter Developer', 'company': 'Nidus Lab'},
      'source': 'job', 'questions': ['Tell me about yourself.'],
    });
    expect(p.jobId, 11);
    final s = AnswerScore.fromJson({'score': 7, 'verdict': 'Good', 'strengths': ['Clear'], 'improve': [], 'better_answer': null});
    expect(s.score, 7);
  });

  group('requests', () {
    test('👎 is shown at once and undone when the server refuses', () async {
      final api = _Api({
        'GET /assistant/conversations/77/': (200, _ok(_chat)),
        'POST /assistant/messages/2/feedback/': (500, {'detail': 'Server error'}),
        'POST /assistant/messages/2/pin/': (200, _ok({})),
      });
      final c = _container(api);
      final sub = c.listen(assistantChatProvider, (_, _) {});
      addTearDown(sub.close);
      final chat = c.read(assistantChatProvider.notifier);
      await chat.open(77);

      final error = await chat.rate(2, 'down', reason: 'wrong', note: ' Made up ');
      expect(error, isNotNull);
      expect(c.read(assistantChatProvider).messages.last.feedback, isNull);
      expect(api.sent['POST /assistant/messages/2/feedback/']!.$1,
          {'rating': 'down', 'reason': 'wrong', 'note': 'Made up'});

      expect(await chat.togglePin(2), isNull);
      expect(c.read(assistantChatProvider).messages.last.pinned, isTrue);
      expect(api.sent['POST /assistant/messages/2/pin/']!.$1, {'pinned': true});
    });

    test('brief, forget all, search', () async {
      final api = _Api({
        'PATCH /assistant/brief/': (200, _ok({'available': true, 'enabled': false, 'hour': 9})),
        'DELETE /assistant/memories/': (200, _ok({'available': true, 'items': [], 'max': 40})),
        'GET /assistant/search/': (200, _ok([
          {'message_id': 2, 'conversation_id': 77, 'title': 'Matching jobs', 'snippet': 'Here are 2 jobs.', 'at': '2026-11-14T10:00:00Z'},
        ])),
      });
      final repo = _container(api).read(assistantRepositoryProvider);
      await repo.updateBrief(enabled: false);
      expect(api.sent['PATCH /assistant/brief/']!.$1, {'enabled': false});
      await repo.forgetAllMemories();
      expect(api.sent['DELETE /assistant/memories/']!.$2, {'all': 1});
      final hits = (await repo.searchMessages('jobs')).getRight().toNullable()!;
      expect(hits.single.conversationId, 77);
    });
  });

  group('screens', () {
    testWidgets('mock interview: answer → score → results', (t) async {
      final api = _Api({
        'GET /assistant/mock-interview/': (200, _ok({
          'job': {'id': 11, 'title': 'Flutter Developer', 'company': 'Nidus Lab'},
          'source': 'job',
          'questions': ['Tell me about yourself.', 'Why Flutter?'],
        })),
        'POST /assistant/mock-interview/': (200, _ok({
          'score': 8, 'verdict': 'Strong, clear answer',
          'strengths': ['Specific examples'], 'improve': ['Mention results with numbers'],
          'better_answer': 'I build Flutter apps used by 50,000 people…',
        })),
      });
      await _pump(t, const MockInterviewView(jobId: 11), api);
      expect(t.takeException(), isNull);
      expect(find.text('Practising for Flutter Developer at Nidus Lab'), findsOneWidget);
      expect(find.text('Question 1 of 2'), findsOneWidget);
      final submit = find.widgetWithText(FilledButton, 'Submit answer');
      expect(t.widget<FilledButton>(submit).onPressed, isNull);
      await t.enterText(find.byType(TextField), 'I am a Flutter developer with 3 years…');
      await t.pump();
      await t.tap(submit);
      await t.pumpAndSettle();
      expect(api.sent['POST /assistant/mock-interview/']!.$1, {
        'question': 'Tell me about yourself.',
        'answer': 'I am a Flutter developer with 3 years…',
        'job_id': 11,
      });
      expect(find.text('Strong, clear answer'), findsOneWidget);
      expect(find.text('8 / 10'), findsOneWidget);
      expect(t.takeException(), isNull);
      // The feedback card is taller now (Try this one again).
      await t.ensureVisible(find.text('Next question'));
      await t.pumpAndSettle();
      await t.tap(find.text('Next question'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'Because it is fast.');
      await t.pump();
      await t.ensureVisible(find.widgetWithText(FilledButton, 'Submit answer'));
      await t.tap(find.widgetWithText(FilledButton, 'Submit answer'));
      await t.pumpAndSettle();
      // The feedback card is taller now (Try this one again).
      await t.ensureVisible(find.text('See my results'));
      await t.pumpAndSettle();
      await t.tap(find.text('See my results'));
      await t.pumpAndSettle();
      expect(find.text('Interview done!'), findsOneWidget);
      expect(find.textContaining('Your average: 8.0 / 10'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('memory sheet: groups, add, forget one', (t) async {
      final api = _Api({
        'GET /assistant/memories/': (200, _ok(_memories)),
        'DELETE /assistant/memories/1/': (200, _ok({..._memories, 'items': [(_memories['items'] as List)[1]]})),
      });
      await _pump(
        t,
        Scaffold(body: Builder(builder: (ctx) => Center(
          child: TextButton(onPressed: () => showMemorySheet(ctx), child: const Text('open')),
        ))),
        api,
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.text('2 / 40'), findsOneWidget);
      expect(find.textContaining('YOUR PREFERENCES'), findsOneWidget);
      expect(find.textContaining('COMPANIES TO AVOID'), findsOneWidget);
      await t.tap(find.byTooltip('Forget this').first);
      await t.pumpAndSettle();
      // The example chip with the same words comes back once it's forgotten.
      expect(find.text('Only remote jobs'), findsOneWidget);
      expect(find.textContaining('YOUR PREFERENCES'), findsNothing);
      expect(find.text('1 / 40'), findsOneWidget);
    });

    testWidgets('daily brief sheet: switch and time (no ink errors)', (t) async {
      final api = _Api({
        'GET /assistant/brief/': (200, _ok({'available': true, 'enabled': true, 'hour': 8})),
        'PATCH /assistant/brief/': (200, _ok({'available': true, 'enabled': false, 'hour': 8})),
      });
      await _pump(
        t,
        Scaffold(body: Builder(builder: (ctx) => Center(
          child: TextButton(onPressed: () => showBriefSheet(ctx), child: const Text('open')),
        ))),
        api,
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.text('Every day at 8 AM.'), findsOneWidget);
      await t.tap(find.byType(Switch));
      await t.pumpAndSettle();
      expect(api.sent['PATCH /assistant/brief/']!.$1, {'enabled': false});
      expect(find.text('The daily brief is off.'), findsOneWidget);
    });

    testWidgets('answer actions, ⋮ menu and history search', (t) async {
      final api = _Api({
        'GET /assistant/access/': (200, _ok(_access)),
        'GET /assistant/conversations/77/': (200, _ok(_chat)),
        'GET /assistant/conversations/': (200, _ok([
          {'id': 77, 'title': 'Matching jobs', 'updated_at': '2026-11-14T10:00:00Z'},
        ])),
        'GET /assistant/pins/': (200, _ok([
          {'message_id': 2, 'conversation_id': 77, 'title': 'Matching jobs', 'snippet': 'Here are 2 jobs.'},
        ])),
        'GET /assistant/search/': (200, _ok([
          {'message_id': 9, 'conversation_id': 70, 'title': 'Older chat', 'snippet': 'Remote Flutter jobs in Dhaka'},
        ])),
      });
      await _pump(t, const AssistantView(conversationId: 77), api);
      expect(t.takeException(), isNull);
      expect(find.byTooltip('Pin this answer'), findsOneWidget);
      expect(find.byTooltip('Helpful'), findsOneWidget);
      expect(find.byTooltip('Not helpful'), findsOneWidget);
      expect(find.byTooltip('Ask again (a new answer)'), findsOneWidget);

      await t.tap(find.byTooltip('More'));
      await t.pumpAndSettle();
      for (final item in ['Autopilot', 'What Nijo remembers', 'Daily brief', 'Mock interview', "Nijo's activity"]) {
        expect(find.text(item), findsOneWidget, reason: item);
      }
      await t.tapAt(const Offset(10, 10));
      await t.pumpAndSettle();

      await t.tap(find.byTooltip('Chat history'));
      await t.pumpAndSettle();
      expect(find.text('PINNED ANSWERS'), findsOneWidget);
      await t.enterText(find.widgetWithText(TextField, 'Search chats and messages'), 'remote');
      await t.pump(const Duration(milliseconds: 400));
      await t.pumpAndSettle();
      expect(find.text('Remote Flutter jobs in Dhaka'), findsOneWidget);
      expect(api.sent['GET /assistant/search/']!.$2, {'q': 'remote'});
      expect(t.takeException(), isNull);
    });
  });
}
