import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/const/app_theme.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/assistant_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/assistant_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/repository/assistant_repository.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/assistant_view.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

String _sse(List<Map<String, Object?>> events) =>
    events.map((e) => 'data: ${jsonEncode(e)}\n\n').join();

Map<String, Object?> _msg(int id, String role, String content) => {
      'id': id, 'role': role, 'content': content, 'cards': [], 'is_error': false,
      'steps': [], 'created_at': '2026-11-14T10:00:00Z',
    };

final _done = {
  'type': 'done',
  'data': {
    'conversation': {'id': 77, 'title': 'Matching jobs'},
    'messages': [
      _msg(1, 'user', 'Find jobs that match me'),
      _msg(2, 'assistant', 'I found **2 jobs** for you.'),
    ],
  },
};

/// Stream endpoint answers [stream] (as SSE) or [status]; everything else
/// answers from [routes].
class _Api implements HttpClientAdapter {
  final Stream<List<int>>? stream;
  final int status;
  final Map<String, (int, Object)> routes;
  final calls = <String>[];
  _Api({this.stream, this.status = 200, this.routes = const {}});

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body,
      Future<void>? cancel) async {
    final key = '${o.method} ${o.path}';
    calls.add(key);
    if (key == 'POST /assistant/chat/stream/' && stream != null && status == 200) {
      return ResponseBody(stream!.map(Uint8List.fromList), 200, headers: {
        Headers.contentTypeHeader: ['text/event-stream'],
      });
    }
    final (code, json) = routes[key] ?? (404, {'detail': 'Not found'});
    return ResponseBody.fromString(jsonEncode(json), code, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

AssistantRepository _repo(_Api api) =>
    AssistantRepository(dio: Dio(BaseOptions(baseUrl: 'https://x.test'))..httpClientAdapter = api);

void main() {
  test('steps, words and the answer arrive live; split chunks are fine', () async {
    final text = _sse([
      {'type': 'step', 'name': 'search_jobs', 'label': 'Searching jobs', 'state': 'start'},
      {'type': 'step', 'name': 'search_jobs', 'label': 'Searching jobs', 'state': 'done', 'ok': true},
      {'type': 'delta', 'text': 'I found '},
      {'type': 'delta', 'text': '**2 jobs** for you.'},
      _done,
    ]);
    // Cut mid-event to make sure events are buffered across chunks.
    final bytes = utf8.encode(text);
    final api = _Api(stream: Stream.fromIterable([bytes.sublist(0, 37), bytes.sublist(37)]));
    final events = <AssistantLiveEvent>[];
    final r = await _repo(api).sendLive(message: 'Find jobs', onEvent: events.add);

    expect(r.getRight().toNullable()!.conversationId, 77);
    expect(events.whereType<LiveStepEvent>().map((e) => e.done), [false, true]);
    expect(events.whereType<LiveDeltaEvent>().map((e) => e.text).join(),
        'I found **2 jobs** for you.');
    expect(api.calls, ['POST /assistant/chat/stream/']);

    // The pending turn applies them in order.
    var turn = const PendingTurn(text: 'Find jobs');
    for (final e in events) {
      turn = turn.apply(e);
    }
    expect(turn.steps.single.done, isTrue);
    expect(turn.liveText, 'I found **2 jobs** for you.');
    expect(turn.apply(const LiveResetEvent()).liveText, isEmpty);
  });

  test('no stream on this server → the normal request', () async {
    final api = _Api(status: 404, routes: {
      'POST /assistant/chat/': (200, {'data': _done['data']!}),
    });
    final r = await _repo(api).sendLive(message: 'Hi', onEvent: (_) {});
    expect(r.isRight(), isTrue);
    expect(api.calls, ['POST /assistant/chat/stream/', 'POST /assistant/chat/']);
  });

  test('refusal before streaming (429) keeps the normal error', () async {
    final api = _Api(status: 429, routes: {
      'POST /assistant/chat/': (429, {'detail': "You've used today's messages."}),
    });
    final f = (await _repo(api).sendLive(message: 'Hi', onEvent: (_) {}))
        .getLeft()
        .toNullable()!;
    expect(f.code, '429');
    expect(f.message, "You've used today's messages.");
  });

  test('error event and a dropped stream', () async {
    final err = await _repo(_Api(
      stream: Stream.value(utf8.encode(_sse([
        {'type': 'error', 'detail': 'Nijo is busy. Try again in a minute.'},
      ]))),
    )).sendLive(message: 'Hi', onEvent: (_) {});
    expect(err.getLeft().toNullable()!.message, 'Nijo is busy. Try again in a minute.');

    final dropped = await _repo(_Api(
      stream: Stream.value(utf8.encode(_sse([
        {'type': 'delta', 'text': 'Half an ans'},
      ]))),
    )).sendLive(message: 'Hi', onEvent: (_) {});
    expect(dropped.getLeft().toNullable()!.code, AssistantRepository.interrupted);
  });

  testWidgets('the live answer shows steps and words while it streams', (t) async {
    t.view.physicalSize = const Size(360, 780);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final controller = StreamController<List<int>>();
    final api = _Api(stream: controller.stream, routes: {
      'GET /assistant/access/': (200, {'data': {'allowed': true, 'message_limit': null}}),
    });
    final dio = Dio(BaseOptions(baseUrl: 'https://x.test'))..httpClientAdapter = api;
    await t.pumpWidget(ProviderScope(
      overrides: [dioProvider.overrideWithValue(dio)],
      child: MaterialApp(
        theme: buildAppTheme(),
        home: Builder(
          builder: (ctx) => MediaQuery(
            data: MediaQuery.of(ctx).copyWith(disableAnimations: true),
            child: MediaQuery.withClampedTextScaling(
              minScaleFactor: 1.3,
              maxScaleFactor: 1.3,
              child: const AssistantView(),
            ),
          ),
        ),
      ),
    ));
    await t.pumpAndSettle();
    await t.tap(find.text('Find jobs that match me'));
    await t.pump();
    controller.add(utf8.encode(_sse([
      {'type': 'step', 'name': 'search_jobs', 'label': 'Searching jobs', 'state': 'start'},
    ])));
    await t.pump(const Duration(milliseconds: 50));
    expect(find.text('working…'), findsOneWidget);
    expect(find.text('Searching jobs'), findsOneWidget);

    controller.add(utf8.encode(_sse([
      {'type': 'step', 'name': 'search_jobs', 'label': 'Searching jobs', 'state': 'done', 'ok': true},
      {'type': 'delta', 'text': 'I found **2 jobs** that fit'},
    ])));
    await t.pump(const Duration(milliseconds: 50));
    expect(find.text('writing…'), findsOneWidget);
    expect(find.textContaining('2 jobs', findRichText: true), findsOneWidget);
    expect(t.takeException(), isNull);

    controller.add(utf8.encode(_sse([_done])));
    unawaited(controller.close()); // awaiting it would stall the test clock
    await t.pump(const Duration(milliseconds: 50));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('writing…'), findsNothing);
    expect(find.textContaining('for you.', findRichText: true), findsOneWidget);
    await t.pump(const Duration(seconds: 5)); // let timers settle
  });
}
