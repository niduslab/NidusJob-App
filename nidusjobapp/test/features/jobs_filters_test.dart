import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/const/app_theme.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/provider/all_jobs_provider.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/all_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/jobs_filter_sheet.dart';
import 'package:nidusjob_mobile/src/features/search/model/job_filter_options.dart';
import 'package:nidusjob_mobile/src/features/search/provider/search_provider.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

/// Answers the two list endpoints; records each call's query.
class _FakeApi implements HttpClientAdapter {
  final calls = <(String, Map<String, dynamic>)>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async {
    final key = '${o.method} ${Uri.parse(o.path).path}';
    calls.add((key, Map.of(o.queryParameters)));
    final Object json = switch (key) {
      'GET /jobs/posts/' => {
        'results': [
          {'id': 1, 'job_title': 'Plain job', 'company_name': 'A'},
        ],
        'next': null,
      },
      'POST /ai/search/jobs/' => {
        'results': [_searchJob],
        'pagination': {'total_results': 1, 'has_next': false},
      },
      'GET /jobs/categories/' => {'results': []},
      _ => {'detail': 'Not found'},
    };
    return ResponseBody.fromString(
      jsonEncode(json),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const _searchJob = {
  'job_id': 9,
  'job_title': 'Flutter Developer',
  'company_name': 'NidusLab',
  'city': 'Dhaka',
  'country': 'Bangladesh',
  'location': 'remote',
  'contract_type': 'part_time',
  'salary_min': '30000.00',
  'salary_max': '0.00',
  'salary_currency': 'BDT',
  'job_description': '<p>Build apps</p>',
  'posted_date': '2026-11-15T10:00:00Z',
};

ProviderContainer _container(_FakeApi api) {
  final c = ProviderContainer(
    overrides: [dioProvider.overrideWithValue(Dio()..httpClientAdapter = api)],
  );
  addTearDown(c.dispose);
  // Keep the list alive (no screen listens to it here).
  c.listen(allJobsProvider, (_, _) {});
  _current = c;
  return c;
}

/// Waits until the first page has loaded (up to 2 s).
late ProviderContainer _current;
Future<void> _settle() async {
  for (var i = 0; i < 100 && _current.read(allJobsProvider).isLoading; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

void main() {
  test('search results keep location, work mode, job type and salary', () {
    final job = JobModel.fromSearch(Map.of(_searchJob));
    expect(job.location, 'Dhaka, Bangladesh');
    expect(job.workType, 'Remote');
    expect(job.jobType, 'Part-time');
    expect(job.salaryMin, 30000);
    expect(job.salaryMax, isNull); // "0.00" = not disclosed
    expect(job.description, 'Build apps');
  });

  test('labels for filter values', () {
    expect(labelFor(kJobTypeOptions, 'full_time'), 'Full Time');
    expect(labelFor(kCategoryOptions, 'it_software'), 'IT & Software');
    expect(labelFor(kCategoryOptions, 'data-science'), 'Data Science');
  });

  group('Jobs tab list', () {
    test('no filters: the plain list', () async {
      final api = _FakeApi();
      final c = _container(api);
      await _settle();
      expect(api.calls.single.$1, 'GET /jobs/posts/');
      expect(c.read(allJobsProvider).items.single.title, 'Plain job');
    });

    test('with filters: the web search, empty keyword is fine', () async {
      final api = _FakeApi();
      final c = _container(api);
      await _settle();
      await c
          .read(allJobsProvider.notifier)
          .applyFilters(
            const SearchFilters(locationQuery: 'Dhaka', jobType: 'part_time'),
          );
      final (key, q) = api.calls.last;
      expect(key, 'POST /ai/search/jobs/');
      expect(q['search_query'], '');
      expect(q['location_query'], 'Dhaka');
      expect(q['job_type'], 'part_time');
      expect(q['page'], 1);
      expect(c.read(allJobsProvider).items.single.title, 'Flutter Developer');
    });

    test('"Remote only" with filters goes into the keyword', () async {
      final api = _FakeApi();
      final c = _container(api);
      await _settle();
      await c.read(allJobsProvider.notifier).setFilter('remote');
      await c
          .read(allJobsProvider.notifier)
          .applyFilters(const SearchFilters(jobCategory: 'design'));
      final (key, q) = api.calls.last;
      expect(key, 'POST /ai/search/jobs/');
      expect(q['search_query'], 'remote');
      expect(q['job_category'], 'design');
    });

    test('clearing filters goes back to the plain list', () async {
      final api = _FakeApi();
      final c = _container(api);
      await _settle();
      final n = c.read(allJobsProvider.notifier);
      await n.applyFilters(const SearchFilters(jobType: 'internship'));
      await n.applyFilters(SearchFilters.empty);
      expect(api.calls.last.$1, 'GET /jobs/posts/');
    });
  });

  testWidgets('chosen filters show as removable chips', (tester) async {
    final api = _FakeApi();
    final c = ProviderContainer(
      overrides: [
        dioProvider.overrideWithValue(Dio()..httpClientAdapter = api),
      ],
    );
    addTearDown(c.dispose);
    c
        .read(jobsFiltersProvider.notifier)
        .set(const SearchFilters(locationQuery: 'Dhaka', jobType: 'full_time'));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: AllJobsView(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Remove filter Dhaka'), findsOneWidget);
    expect(find.bySemanticsLabel('Remove filter Full Time'), findsOneWidget);
    expect(find.text('Clear all'), findsOneWidget);
    expect(find.textContaining('your filters'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Remove filter Dhaka'));
    await tester.pumpAndSettle();
    expect(c.read(jobsFiltersProvider).locationQuery, '');
    expect(c.read(jobsFiltersProvider).jobType, 'full_time');

    await tester.tap(find.text('Clear all'));
    await tester.pumpAndSettle();
    expect(c.read(jobsFiltersProvider).hasAny, isFalse);
    expect(find.text('Clear all'), findsNothing);
  });

  testWidgets(
    'filter sheet on a small phone: above the tab bar, scrolls, no overflow',
    (tester) async {
      tester.view.physicalSize = const Size(720, 1440); // 360 x 720
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final api = _FakeApi();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dioProvider.overrideWithValue(Dio()..httpClientAdapter = api),
          ],
          child: MaterialApp(
            theme: buildAppTheme(),
            // Like the app shell: the tab's own navigator above a bottom bar.
            home: Scaffold(
              extendBody: true,
              bottomNavigationBar: const ColoredBox(
                color: Colors.black,
                child: SizedBox(height: 90, width: double.infinity),
              ),
              body: Navigator(
                onGenerateRoute: (_) => MaterialPageRoute(
                  builder: (ctx) => Center(
                    child: TextButton(
                      onPressed: () => showJobsFilterSheet(
                        ctx,
                        current: SearchFilters.empty,
                      ),
                      child: const Text('open'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // The sheet's button is not hidden under the tab bar.
      expect(find.text('Show all jobs').hitTestable(), findsOneWidget);

      // Web-style groups: closed until tapped; one open at a time.
      expect(find.text('Not Required'), findsNothing);
      await tester.tap(find.text('Education'));
      await tester.pumpAndSettle();
      // The last option is reachable by scrolling, no overflow.
      await tester.scrollUntilVisible(
        find.text('Not Required'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Not Required').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Choosing closes the group; the group shows the choice and the badge.
      await tester.tap(find.text('Not Required'));
      await tester.pumpAndSettle();
      expect(find.text('Diploma'), findsNothing);
      expect(find.bySemanticsLabel('Education, Not Required'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('Show jobs'), findsOneWidget);

      // Opening another group closes nothing else wrongly; choosing the same
      // option again clears it.
      await tester.tap(find.text('Education'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Not Required').last,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Not Required').last);
      await tester.pumpAndSettle();
      expect(find.text('1'), findsNothing);
      expect(find.text('Show all jobs'), findsOneWidget);
    },
  );
}
