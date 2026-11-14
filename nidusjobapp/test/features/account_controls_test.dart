import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/const/app_theme.dart';
import 'package:nidusjob_mobile/src/features/auth/model/account_options.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/account_options_provider.dart';
import 'package:nidusjob_mobile/src/features/auth/repository/auth_repository.dart';
import 'package:nidusjob_mobile/src/features/settings/view/account_action_view.dart';

/// Answers by method + path; records what was sent.
class _FakeApi implements HttpClientAdapter {
  final Map<String, (int, Object)> routes;
  final sent = <String, Object?>{};
  _FakeApi(this.routes);

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body,
      Future<void>? cancel) async {
    final key = '${o.method} ${Uri.parse(o.path).path}';
    sent[key] = o.data;
    final (status, json) = routes[key] ?? (404, {'detail': 'Not found'});
    return ResponseBody.fromString(jsonEncode(json), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

AuthRepository _repo(_FakeApi api) {
  final dio = Dio()..httpClientAdapter = api;
  final jar = PersistCookieJar(
      storage: FileStorage(Directory.systemTemp.createTempSync('jar').path));
  return AuthRepository(dio: dio, cookieJar: jar);
}

const _login = 'POST /api/v1/auth/login/';

void main() {
  // Auth endpoints read the base URL from .env.
  setUpAll(() => dotenv.testLoad(
      fileInput: 'API_BASE_URL=https://example.test/api/v1'));

  group('account options', () {
    test('social-only account confirms with the typed word', () {
      final o = AccountOptions.fromJson({
        'can_deactivate': true,
        'has_password': false,
        'confirm_words': {'deactivate': 'deactivate', 'delete': 'DELETE'},
      });
      expect(o.hasPassword, isFalse);
      expect(o.deactivateWord, 'DEACTIVATE');
      expect(o.deleteWord, 'DELETE');
      // Missing fields → safe defaults (password, standard words).
      final d = AccountOptions.fromJson(const {});
      expect(d.hasPassword, isTrue);
      expect(d.canDeactivate, isTrue);
      expect(d.deleteWord, 'DELETE');
    });

    test('body: password or typed word, reason trimmed, empties dropped', () {
      expect(
          const AccountConfirm(password: 'pw', reason: ' Privacy ').toJson(),
          {'password': 'pw', 'reason': 'Privacy'});
      expect(const AccountConfirm(confirmText: 'DELETE', reason: '').toJson(),
          {'confirm_text': 'DELETE'});
    });
  });

  group('login of a deactivated account', () {
    for (final (name, body) in [
      ('errors map', {
        'title': 'Account deactivated',
        'errors': {
          'ACCOUNT_DEACTIVATED': ['true'],
          'reactivation_token': ['tok-123'],
        },
      }),
      ('top level', {
        'ACCOUNT_DEACTIVATED': true,
        'reactivation_token': 'tok-123',
        'detail': 'Your account is deactivated.',
      }),
      ('details', {
        'details': {
          'ACCOUNT_DEACTIVATED': ['True'],
          'reactivation_token': ['tok-123'],
        },
      }),
    ]) {
      test('token found ($name)', () async {
        final api = _FakeApi({_login: (403, body)});
        final r = await _repo(api).login(email: 'a@b.c', password: 'pw');
        final f = r.getLeft().toNullable()!;
        expect(f.code, 'ACCOUNT_DEACTIVATED');
        expect(f.data, 'tok-123');
        expect(f.message, isNot(contains('tok-123'))); // never shown
      });
    }

    test('a wrong password stays an ordinary error', () async {
      final api = _FakeApi({
        _login: (400, {
          'errors': {'non_field_errors': ['Incorrect password.']},
        }),
      });
      final f = (await _repo(api).login(email: 'a@b.c', password: 'x'))
          .getLeft()
          .toNullable()!;
      expect(f.code, isNull);
      expect(f.message, 'Incorrect password.');
    });
  });

  group('close / reopen', () {
    test('delete sends confirm_deletion with the typed word', () async {
      final api = _FakeApi({'DELETE /api/v1/auth/profile/': (200, {'message': 'ok'})});
      final r = await _repo(api).deleteAccount(
          const AccountConfirm(confirmText: 'DELETE', reason: 'Privacy'));
      expect(r.isRight(), isTrue);
      expect(api.sent['DELETE /api/v1/auth/profile/'], {
        'confirm_text': 'DELETE',
        'reason': 'Privacy',
        'confirm_deletion': true,
      });
    });

    test('deactivate posts the password; errors come back', () async {
      final api = _FakeApi({
        'POST /api/v1/auth/account/deactivate/': (400, {
          'errors': {'password': ['Incorrect password.']},
        }),
      });
      final r = await _repo(api)
          .deactivateAccount(const AccountConfirm(password: 'nope'));
      expect(r.getLeft().toNullable()!.message, 'Incorrect password.');
      expect(api.sent['POST /api/v1/auth/account/deactivate/'],
          {'password': 'nope'});
    });

    test('reactivate sends the token', () async {
      final api = _FakeApi({
        'POST /api/v1/auth/account/reactivate/': (200, {'message': 'ok'}),
      });
      expect((await _repo(api).reactivateAccount('tok-123')).isRight(), isTrue);
      expect(api.sent['POST /api/v1/auth/account/reactivate/'],
          {'token': 'tok-123'});
    });
  });

  group('screen', () {
    Future<void> pump(WidgetTester t, AccountAction action,
        {required bool hasPassword}) async {
      // 360 px wide (overflow check); tall so the confirm field is built.
      t.view.physicalSize = const Size(360, 1600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(ProviderScope(
        overrides: [
          accountOptionsProvider.overrideWith(
              (ref) async => AccountOptions(hasPassword: hasPassword)),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: MediaQuery.withClampedTextScaling(
            minScaleFactor: 1.3,
            maxScaleFactor: 1.3,
            child: AccountActionView(action: action),
          ),
        ),
      ));
      await t.pumpAndSettle();
    }

    FilledButton button(WidgetTester t) =>
        t.widget<FilledButton>(find.byType(FilledButton));

    testWidgets('delete, social account: enabled only after typing DELETE',
        (t) async {
      await pump(t, AccountAction.delete, hasPassword: false);
      expect(t.takeException(), isNull);
      expect(find.text('Delete your account?'), findsOneWidget);
      expect(find.text('Keep my account'), findsOneWidget);
      expect(button(t).onPressed, isNull);
      await t.enterText(find.byType(TextField), 'dele');
      await t.pump();
      expect(button(t).onPressed, isNull);
      await t.enterText(find.byType(TextField), 'delete'); // any case
      await t.pump();
      expect(button(t).onPressed, isNotNull);
    });

    testWidgets('deactivate, password account: needs the password',
        (t) async {
      await pump(t, AccountAction.deactivate, hasPassword: true);
      expect(t.takeException(), isNull);
      expect(find.text('Deactivate your account?'), findsOneWidget);
      expect(find.text('Enter your password to confirm'), findsOneWidget);
      expect(button(t).onPressed, isNull);
      await t.tap(find.text('Taking a break'));
      await t.enterText(find.byType(TextField), 'secret');
      await t.pump();
      expect(button(t).onPressed, isNotNull);
    });
  });
}
