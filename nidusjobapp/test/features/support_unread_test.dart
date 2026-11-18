import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/features/auth/model/user_model.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/messaging/provider/messaging_provider.dart';
import 'package:nidusjob_mobile/src/features/support/provider/support_provider.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/services/websocket/ws_service.dart';
import 'package:nidusjob_mobile/src/widgets/count_badge.dart';
import 'package:nidusjob_mobile/src/widgets/floating_nav_bar.dart';

/// Answers GET /support/tickets/unread-count/ with [body]; counts calls.
class _FakeApi implements HttpClientAdapter {
  Object body;
  int calls = 0;
  _FakeApi(this.body);

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? _,
    Future<void>? cancel,
  ) async {
    if (Uri.parse(o.path).path.endsWith('/support/tickets/unread-count/')) {
      calls++;
      return ResponseBody.fromString(
        jsonEncode(body),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    return ResponseBody.fromString(
      '{}',
      404,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _FakeWs implements WsService {
  final controller = StreamController<Map<String, dynamic>>.broadcast();
  @override
  Stream<Map<String, dynamic>> get events => controller.stream;
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

class _Auth extends AuthNotifier {
  final bool loggedIn;
  _Auth(this.loggedIn);
  @override
  Future<UserModel?> build() async => loggedIn
      ? const UserModel(
          id: 7,
          slug: 'a',
          email: 'a@b.c',
          userType: 'jobseeker',
          displayName: 'A',
          isActive: true,
          isEmailVerified: true,
        )
      : null;
}

class _Count extends SupportUnreadNotifier {
  final int count;
  _Count(this.count);
  @override
  int build() => count;
}

class _NoChat extends ChatUnreadNotifier {
  @override
  int build() => 0;
}

({ProviderContainer c, _FakeApi api, _FakeWs ws}) _setup({
  required bool loggedIn,
  Object body = const {'count': 3},
}) {
  final api = _FakeApi(body);
  final ws = _FakeWs();
  final c = ProviderContainer(
    overrides: [
      authProvider.overrideWith(() => _Auth(loggedIn)),
      dioProvider.overrideWithValue(
        Dio(BaseOptions(baseUrl: 'https://x.test/api/v1'))
          ..httpClientAdapter = api,
      ),
      wsServiceProvider.overrideWithValue(ws),
    ],
  );
  addTearDown(c.dispose);
  c.listen(supportUnreadProvider, (_, _) {}); // keep alive
  return (c: c, api: api, ws: ws);
}

Future<void> _settle() async {
  for (var i = 0; i < 20; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('logged out: 0 and no call', () async {
    final s = _setup(loggedIn: false);
    await s.c.read(authProvider.future);
    await _settle();
    expect(s.c.read(supportUnreadProvider), 0);
    expect(s.api.calls, 0);
  });

  test('logged in: count from the server (plain and wrapped)', () async {
    final s = _setup(loggedIn: true);
    await s.c.read(authProvider.future);
    await _settle();
    expect(s.c.read(supportUnreadProvider), 3);

    s.api.body = {
      'success': true,
      'data': {'count': 120},
    };
    await s.c.read(supportUnreadProvider.notifier).refresh();
    expect(s.c.read(supportUnreadProvider), 120);
  });

  test('live support notification refreshes; others do not', () async {
    final s = _setup(loggedIn: true);
    await s.c.read(authProvider.future);
    await _settle();
    final before = s.api.calls;

    s.ws.controller.add({
      'type': 'notification',
      'data': {'notification_type': 'job_application_status'},
    });
    await _settle();
    expect(s.api.calls, before);

    s.api.body = {'count': 1};
    s.ws.controller.add({
      'type': 'notification',
      'data': {'notification_type': 'support_ticket_replied'},
    });
    await _settle();
    expect(s.api.calls, before + 1);
    expect(s.c.read(supportUnreadProvider), 1);
  });

  testWidgets('count badge: hidden at 0, 99+ above 99', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Column(children: [CountBadge(0), CountBadge(4), CountBadge(150)]),
      ),
    );
    expect(find.text('0'), findsNothing);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('99+'), findsOneWidget);
  });

  for (final unread in [0, 2]) {
    testWidgets('Settings tab dot when unread = $unread', (t) async {
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            supportUnreadProvider.overrideWith(() => _Count(unread)),
            chatUnreadProvider.overrideWith(_NoChat.new),
          ],
          child: const MaterialApp(
            home: Scaffold(bottomNavigationBar: FloatingNavBar()),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('nav-dot')),
        unread > 0 ? findsOneWidget : findsNothing,
      );
      expect(
        find.bySemanticsLabel('Settings, new support reply'),
        unread > 0 ? findsOneWidget : findsNothing,
      );
    });
  }
}
