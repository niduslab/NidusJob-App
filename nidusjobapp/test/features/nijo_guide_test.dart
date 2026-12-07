import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/const/app_theme.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_guide.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<List<String>> openGuide(WidgetTester tester) async {
    final tried = <String>[];
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      // No auto-play, so the test controls the slides.
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => showNijoGuide(context, onTry: tried.add),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return tried;
  }

  testWidgets('opens on step 1 and marks the guide seen', (tester) async {
    SharedPreferences.setMockInitialValues({});
    expect(await nijoGuideSeen(), isFalse);
    await openGuide(tester);

    expect(find.text('How to use Nijo'), findsOneWidget);
    expect(find.text('Meet Nijo, your job-search helper'), findsOneWidget);
    expect(find.text('Back'), findsNothing);
    expect(await nijoGuideSeen(), isTrue);
  });

  testWidgets('Next, then Try it puts the example in the box', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final tried = await openGuide(tester);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Ask in your own words'), findsOneWidget);

    await tester.tap(find.text('Try it'));
    await tester.pumpAndSettle();
    expect(tried, ['Find remote React jobs in Dhaka']);
    expect(find.text('How to use Nijo'), findsNothing);
  });

  testWidgets('বাংলা switches the words and is remembered', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await openGuide(tester);

    await tester.tap(find.text('বাংলা'));
    await tester.pumpAndSettle();
    expect(find.text('নিজো কীভাবে ব্যবহার করবেন'), findsOneWidget);
    final p = await SharedPreferences.getInstance();
    expect(p.getString('nj-guide-lang'), 'bn');
  });

  testWidgets('the last step offers Start chatting', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await openGuide(tester);

    for (var i = 0; i < 10; i++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }
    expect(find.text("You're always in control"), findsOneWidget);
    expect(find.text('Next'), findsNothing);
    await tester.tap(find.text('Start chatting'));
    await tester.pumpAndSettle();
    expect(find.text('How to use Nijo'), findsNothing);
  });
}
