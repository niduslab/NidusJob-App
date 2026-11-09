import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/features/companies/view/companies_view.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

Map<String, dynamic> _company(int id, String name, String industry,
        {int jobs = 0, bool verified = false, String? size = '11-50'}) =>
    {
      'company_id': id,
      'company_slug': 'c$id',
      'company_name': name,
      'industry': industry,
      'company_logo': null,
      'company_size': size,
      'location': 'Gazipur, Dhaka Division, 1700, Bangladesh',
      'company_url': 'https://example.com',
      'open_positions': jobs,
      'is_verified': verified,
    };

/// Real shape of `GET /auth/companies/` (`data` + `meta.total_count`).
final _page = {
  'success': true,
  'data': [
    _company(1, 'UNA Mart', 'E-commerce / Online Retail Business'),
    _company(2, 'Nidus Job With A Very Long Company Name Limited',
        'it_software',
        jobs: 57, verified: true, size: '1000+'),
    _company(3, 'AZKINC', 'it_software', jobs: 1, size: null),
  ],
  'meta': {'total_count': 26, 'has_next': true},
};

class _FakeAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    return ResponseBody.fromString(jsonEncode(_page), 200, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  testWidgets('cards fit a 360px phone; header shows the real total',
      (t) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = _FakeAdapter();

    await t.pumpWidget(ProviderScope(
      overrides: [dioProvider.overrideWithValue(dio)],
      child: const MaterialApp(home: CompaniesView()),
    ));
    await t.pumpAndSettle();

    expect(t.takeException(), isNull); // no RenderFlex overflow
    expect(find.text('26 companies hiring on NidusJob'), findsOneWidget);
    expect(find.text('E-commerce / Online Retail Business'), findsOneWidget);
    expect(find.text('IT Software'), findsNWidgets(2));
    expect(find.text('Gazipur, Bangladesh'), findsNWidgets(3));
    expect(find.text('57 open jobs'), findsOneWidget);
    expect(find.text('1 open job'), findsOneWidget);
    expect(find.text('No open jobs'), findsOneWidget);
    expect(find.byTooltip('Verified Company'), findsOneWidget);
  });
}
