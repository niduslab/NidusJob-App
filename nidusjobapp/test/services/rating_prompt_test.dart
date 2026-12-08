import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/services/rating/rating_prompt.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late DateTime clock;
  late int asked;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    clock = DateTime(2026, 12, 1, 10);
    asked = 0;
    RatingPrompt.now = () => clock;
    RatingPrompt.isAvailable = () async => true;
    RatingPrompt.requestReview = () async => asked++;
    RatingPrompt.delay = Duration.zero;
  });

  test('never asks in the first two days, however many wins', () async {
    await RatingPrompt.markFirstOpen();
    for (var i = 0; i < 5; i++) {
      expect(await RatingPrompt.recordWin(), isFalse);
    }
    clock = clock.add(const Duration(days: 1, hours: 23));
    expect(await RatingPrompt.recordWin(), isFalse);
    expect(asked, 0);
  });

  test('asks on the second win once the app is two days old', () async {
    await RatingPrompt.markFirstOpen();
    clock = clock.add(const Duration(days: 3));
    expect(await RatingPrompt.recordWin(), isFalse); // 1 win
    expect(await RatingPrompt.recordWin(), isTrue); // 2 wins
    expect(asked, 1);
  });

  test('waits 90 days before asking again, and stops after 3 asks', () async {
    await RatingPrompt.markFirstOpen();
    clock = clock.add(const Duration(days: 3));
    await RatingPrompt.recordWin();
    expect(await RatingPrompt.recordWin(), isTrue);

    // Soon after: no, even with more wins.
    clock = clock.add(const Duration(days: 30));
    await RatingPrompt.recordWin();
    expect(await RatingPrompt.recordWin(), isFalse);

    // Wins during the wait still count, so after it the ask may come on
    // the first or the second win — exactly once per round.
    for (var round = 2; round <= 3; round++) {
      clock = clock.add(const Duration(days: 91));
      final results = [
        await RatingPrompt.recordWin(),
        await RatingPrompt.recordWin(),
      ];
      expect(results.where((r) => r).length, 1, reason: 'ask $round');
    }
    clock = clock.add(const Duration(days: 365));
    await RatingPrompt.recordWin();
    expect(await RatingPrompt.recordWin(), isFalse);
    expect(asked, 3);
  });

  test('does nothing when the review popup is not available', () async {
    RatingPrompt.isAvailable = () async => false;
    await RatingPrompt.markFirstOpen();
    clock = clock.add(const Duration(days: 3));
    await RatingPrompt.recordWin();
    expect(await RatingPrompt.recordWin(), isFalse);
    expect(asked, 0);
  });

  test('markFirstOpen keeps the first date', () async {
    await RatingPrompt.markFirstOpen();
    clock = clock.add(const Duration(days: 10));
    await RatingPrompt.markFirstOpen(); // later opens don't reset it
    await RatingPrompt.recordWin();
    expect(await RatingPrompt.recordWin(), isTrue);
  });
}
