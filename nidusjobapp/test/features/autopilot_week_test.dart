import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/const/app_theme.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/autopilot_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/autopilot_week.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/autopilot_widgets.dart';

Map<String, Object?> _day(String date, String weekday, int count,
        [List<Map<String, Object?>> jobs = const []]) =>
    {'date': date, 'weekday': weekday, 'count': count, 'jobs': jobs};

final _rule = AutoApplyData.fromJson({
  'enabled': true,
  'cv': 'General CV',
  'cv_follows_primary': false,
  'cv_routes': [
    {'titles': ['Data analyst'], 'resume_id': 12, 'cv': 'Data CV'},
  ],
  'titles': ['Data analyst', 'BI developer'],
  'week': [
    _day('2026-12-01', 'Tue', 0),
    _day('2026-12-02', 'Wed', 2, [
      {'job_id': 5, 'title': 'Data Analyst', 'company': 'Acme',
        'at': '2026-12-02T09:30:00Z', 'match': 82, 'source': 'rule', 'url': ''},
    ]),
    _day('2026-12-03', 'Thu', 0),
    _day('2026-12-04', 'Fri', 1, [
      {'job_id': 6, 'title': 'BI Developer', 'company': 'Pathao',
        'at': '2026-12-04T11:00:00Z', 'match': null, 'source': 'chat', 'url': ''},
    ]),
    _day('2026-12-05', 'Sat', 0),
    _day('2026-12-06', 'Sun', 0),
    _day('2026-12-07', 'Mon', 0),
  ],
});

Widget _app(Widget child) => ProviderScope(
      child: MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    );

void main() {
  test('parses the week and each CV rule’s resume id', () {
    expect(_rule.week, hasLength(7));
    expect(_rule.week[1].count, 2);
    expect(_rule.week[1].jobs.single.title, 'Data Analyst');
    expect(_rule.cvRoutes.single.resumeId, 12);
    expect(AutoApplyData.fromJson({}).week, isEmpty);
  });

  testWidgets('week chart: totals, today, and the latest busy day open',
      (tester) async {
    await tester.pumpWidget(_app(AutopilotWeek(week: _rule.week)));

    expect(find.text('This week'), findsOneWidget);
    expect(find.text('3 applications'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    // Friday (the latest day with any) is open.
    expect(find.text('BI Developer'), findsOneWidget);
    expect(find.text('Data Analyst'), findsNothing);

    await tester.tap(find.bySemanticsLabel(RegExp('^Wednesday')));
    await tester.pump();
    expect(find.text('Data Analyst'), findsOneWidget);
    expect(find.textContaining('…and 1 more'), findsOneWidget);
    expect(find.text('BI Developer'), findsNothing);
  });

  testWidgets('CV rules sheet: add a rule, pick its CV, save', (tester) async {
    final options = AutopilotOptions.fromJson({
      'cvs': [
        {'id': 11, 'name': 'General CV', 'primary': true},
        {'id': 12, 'name': 'Data CV', 'primary': false},
      ],
      'suggested_titles': ['Product manager'],
    })!;
    Map<String, dynamic>? saved;
    await tester.pumpWidget(_app(Builder(
      builder: (context) => TextButton(
        onPressed: () => showCvRulesSheet(context,
            preview: _rule,
            options: options,
            onSave: (c) async {
              saved = c;
              return null;
            }),
        child: const Text('open'),
      ),
    )));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('RULE 1 · FOR THESE JOBS'), findsOneWidget);
    expect(find.text('Data analyst'), findsOneWidget);

    await tester.ensureVisible(find.text('Add another rule'));
    await tester.tap(find.text('Add another rule'));
    await tester.pumpAndSettle();
    // A new rule with no titles or CV can't be saved yet.
    expect(find.text('Each rule needs at least one job title and a CV.'),
        findsOneWidget);

    await tester.ensureVisible(find.byType(TextField).last);
    await tester.enterText(find.byType(TextField).last, 'Product owner');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    final picker = find.byType(DropdownButtonFormField<int>).at(1);
    await tester.ensureVisible(picker);
    await tester.tap(picker);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Data CV').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saved, {
      'cv_routes': [
        {'titles': ['Data analyst'], 'resume_id': 12},
        {'titles': ['Product owner'], 'resume_id': 12},
      ],
      'resume_id': 11,
    });
  });
}
