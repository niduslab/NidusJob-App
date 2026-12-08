import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Asks for a Play Store rating with Google's own in-app review popup —
/// only after good moments (an application sent, a strong mock interview),
/// never on launch.
///
/// Rules: the app has been around for [minAge]; at least [winsNeeded] good
/// moments since the last ask; at most once per [gap] and [maxAsks] times
/// ever. Google adds its own limit on top, so the popup may not show even
/// when asked.
class RatingPrompt {
  RatingPrompt._();

  static const minAge = Duration(days: 2);
  static const gap = Duration(days: 90);
  static const winsNeeded = 2;
  static const maxAsks = 3;

  static const _firstOpenKey = 'nj-rate-first-open';
  static const _winsKey = 'nj-rate-wins';
  static const _lastAskKey = 'nj-rate-last-ask';
  static const _asksKey = 'nj-rate-asks';

  /// Overridable in tests.
  @visibleForTesting
  static DateTime Function() now = DateTime.now;
  @visibleForTesting
  static Future<bool> Function() isAvailable =
      () => InAppReview.instance.isAvailable();
  @visibleForTesting
  static Future<void> Function() requestReview =
      () => InAppReview.instance.requestReview();

  /// How long to wait after the good moment, so the screen has settled
  /// (a sheet closing, a snackbar showing).
  @visibleForTesting
  static Duration delay = const Duration(milliseconds: 1500);

  /// Call once at startup: remembers when the app was first opened.
  static Future<void> markFirstOpen() async {
    try {
      final p = await SharedPreferences.getInstance();
      if (!p.containsKey(_firstOpenKey)) {
        await p.setInt(_firstOpenKey, now().millisecondsSinceEpoch);
      }
    } catch (_) {}
  }

  /// A good moment happened. Asks for a rating when the rules allow it.
  /// Returns whether it asked (for tests); never throws.
  static Future<bool> recordWin() async {
    try {
      final p = await SharedPreferences.getInstance();
      final t = now();
      final first = p.getInt(_firstOpenKey);
      if (first == null) {
        await p.setInt(_firstOpenKey, t.millisecondsSinceEpoch);
      }
      final wins = (p.getInt(_winsKey) ?? 0) + 1;
      await p.setInt(_winsKey, wins);

      final asks = p.getInt(_asksKey) ?? 0;
      final lastAsk = p.getInt(_lastAskKey);
      final age = first == null
          ? Duration.zero
          : t.difference(DateTime.fromMillisecondsSinceEpoch(first));
      final sinceAsk = lastAsk == null
          ? null
          : t.difference(DateTime.fromMillisecondsSinceEpoch(lastAsk));
      if (wins < winsNeeded ||
          age < minAge ||
          asks >= maxAsks ||
          (sinceAsk != null && sinceAsk < gap)) {
        return false;
      }
      if (!await isAvailable()) return false;

      await p.setInt(_lastAskKey, t.millisecondsSinceEpoch);
      await p.setInt(_asksKey, asks + 1);
      await p.setInt(_winsKey, 0);
      if (delay > Duration.zero) await Future<void>.delayed(delay);
      await requestReview();
      return true;
    } catch (_) {
      return false;
    }
  }
}
