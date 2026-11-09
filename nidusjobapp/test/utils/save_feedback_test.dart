import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/features/companies/view/saved_companies_view.dart';
import 'package:nidusjob_mobile/src/features/saved_jobs/view/saved_jobs_view.dart';
import 'package:nidusjob_mobile/src/utils/save_feedback.dart';

void main() {
  late BuildContext ctx;

  Future<void> pump(WidgetTester t) {
    final router = GoRouter(routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(
          body: Builder(builder: (c) {
            ctx = c;
            return const SizedBox();
          }),
        ),
      ),
      GoRoute(
        path: SavedJobsView.routePath,
        builder: (_, _) => const Scaffold(body: Text('saved jobs page')),
      ),
      GoRoute(
        path: SavedCompaniesView.routePath,
        builder: (_, _) => const Scaffold(body: Text('saved companies page')),
      ),
    ]);
    return t.pumpWidget(MaterialApp.router(routerConfig: router));
  }

  testWidgets('saved job → "Job saved" + View opens Saved Jobs', (t) async {
    await pump(t);
    ctx.showSaveToast(thing: SavedThing.job, saved: true);
    await t.pumpAndSettle();
    expect(find.text('Job saved'), findsOneWidget);
    await t.tap(find.text('View'));
    await t.pumpAndSettle();
    expect(find.text('saved jobs page'), findsOneWidget);
  });

  testWidgets('saved company → View opens Saved Companies', (t) async {
    await pump(t);
    ctx.showSaveToast(thing: SavedThing.company, saved: true);
    await t.pumpAndSettle();
    expect(find.text('Company saved'), findsOneWidget);
    await t.tap(find.text('View'));
    await t.pumpAndSettle();
    expect(find.text('saved companies page'), findsOneWidget);
  });

  testWidgets('removed → message + Undo runs the callback', (t) async {
    await pump(t);
    var undone = false;
    ctx.showSaveToast(
      thing: SavedThing.company,
      saved: false,
      onUndo: () => undone = true,
    );
    await t.pumpAndSettle();
    expect(find.text('Removed from saved companies'), findsOneWidget);
    await t.tap(find.text('Undo'));
    await t.pumpAndSettle();
    expect(undone, isTrue);
  });

  testWidgets('showView: false hides View (already on the saved list)',
      (t) async {
    await pump(t);
    ctx.showSaveToast(thing: SavedThing.job, saved: true, showView: false);
    await t.pumpAndSettle();
    expect(find.text('Job saved'), findsOneWidget);
    expect(find.text('View'), findsNothing);
  });
}
