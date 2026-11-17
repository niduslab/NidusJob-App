import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/const/app_theme.dart';
import 'package:nidusjob_mobile/src/features/search/view/search_sheet.dart';

Future<void> _pump(WidgetTester tester, {required bool reduceMotion}) =>
    tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buildAppTheme(),
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduceMotion),
            child: Scaffold(body: RotatingSearchBar(onTap: () {})),
          ),
        ),
      ),
    );

/// The placeholder text currently shown in the bar.
String _shown(WidgetTester tester) => tester
    .widgetList<Text>(
      find.descendant(
        of: find.byType(RotatingSearchBar),
        matching: find.byType(Text),
      ),
    )
    .first
    .data!;

void main() {
  testWidgets('placeholder types letter by letter, then the next phrase', (
    tester,
  ) async {
    await _pump(tester, reduceMotion: false);
    await tester.pump(const Duration(milliseconds: 80));
    final early = _shown(tester);
    await tester.pump(const Duration(milliseconds: 300));
    final later = _shown(tester);
    expect(later.length, greaterThan(early.length));
    expect('Find anything…'.startsWith(later), isTrue);

    // Typed, paused, deleted, next phrase.
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 70));
    }
    expect(_shown(tester), isNot('Find anything…'));
    await tester.pumpWidget(const SizedBox()); // stop timers
  });

  testWidgets('animations off: whole phrases swap, nothing types', (
    tester,
  ) async {
    await _pump(tester, reduceMotion: true);
    await tester.pump();
    expect(_shown(tester), 'Find anything…');
    await tester.pump(const Duration(seconds: 3));
    expect(_shown(tester), 'Find jobs by title…');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('tap opens the search', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(body: RotatingSearchBar(onTap: () => taps++)),
        ),
      ),
    );
    await tester.tap(find.text('Search'));
    await tester.tap(find.byType(RotatingSearchBar));
    expect(taps, 2);
    await tester.pumpWidget(const SizedBox());
  });
}
