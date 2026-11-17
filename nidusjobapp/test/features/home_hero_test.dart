import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/features/feed/view/home_hero_backdrop.dart';

Future<void> _pump(WidgetTester tester, {required bool reduceMotion}) =>
    tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: const SizedBox(
            width: 360,
            height: 400,
            child: HomeHeroBackdrop(),
          ),
        ),
      ),
    );

void main() {
  testWidgets('hero waves move', (tester) async {
    await _pump(tester, reduceMotion: false);
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('animations off: hero stands still', (tester) async {
    await _pump(tester, reduceMotion: true);
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('hero never takes taps', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Stack(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => taps++,
              child: const SizedBox.expand(),
            ),
            const HomeHeroBackdrop(),
          ],
        ),
      ),
    );
    await tester.tapAt(const Offset(100, 100));
    expect(taps, 1);
    await tester.pumpWidget(const SizedBox());
  });
}
