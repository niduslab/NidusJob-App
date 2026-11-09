import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/features/messaging/provider/messaging_provider.dart';
import 'package:nidusjob_mobile/src/widgets/floating_nav_bar.dart';

class _FakeUnread extends ChatUnreadNotifier {
  final int count;
  _FakeUnread(this.count);
  @override
  int build() => count;
}

void main() {
  Future<List<int>> pump(WidgetTester t, double width,
      {int current = 0, int unread = 0}) async {
    t.view.physicalSize = Size(width, 200);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final taps = <int>[];
    await t.pumpWidget(ProviderScope(
      overrides: [chatUnreadProvider.overrideWith(() => _FakeUnread(unread))],
      child: MaterialApp(
        home: Scaffold(
          bottomNavigationBar:
              FloatingNavBar(currentIndex: current, onTap: taps.add),
        ),
      ),
    ));
    await t.pumpAndSettle();
    return taps;
  }

  for (final w in [320.0, 360.0, 412.0]) {
    testWidgets('all tabs show icon + label without overflow at ${w}dp',
        (t) async {
      await pump(t, w, current: 2, unread: 12);
      expect(t.takeException(), isNull);
      for (final label in ['Home', 'Jobs', 'Companies', 'Settings']) {
        expect(find.text(label), findsOneWidget);
      }
      // Selected tab uses the filled icon; the others the outlined one.
      expect(find.byIcon(Icons.business_rounded), findsOneWidget);
      expect(find.byIcon(Icons.home_outlined), findsOneWidget);
      expect(find.text('9+'), findsOneWidget); // unread badge caps at 9+
    });
  }

  testWidgets('tapping a tab — and the current tab — reports the index',
      (t) async {
    final taps = await pump(t, 390);
    await t.tap(find.text('Jobs'));
    await t.tap(find.text('Home')); // current tab → shell resets to its root
    expect(taps, [1, 0]);
  });

  testWidgets('no badge when there are no unread messages', (t) async {
    await pump(t, 390);
    expect(find.text('0'), findsNothing);
    expect(find.bySemanticsLabel('Messages'), findsOneWidget);
  });
}
