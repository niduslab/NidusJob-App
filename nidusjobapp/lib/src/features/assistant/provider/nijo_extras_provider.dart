import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/autopilot_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_extras_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/assistant_provider.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ── Search & pins (chat history sheet) ───────────────────────────────────────

/// Pinned answers.
final assistantPinsProvider =
    FutureProvider.autoDispose<List<AssistantMessageRef>>((ref) async {
  final result = await ref.watch(assistantRepositoryProvider).getPins();
  return result.fold((f) => throw f.message, (l) => l);
});

/// What was said, across the user's chats (2+ characters).
final assistantSearchProvider = FutureProvider.autoDispose
    .family<List<AssistantMessageRef>, String>((ref, q) async {
  final result = await ref.watch(assistantRepositoryProvider).searchMessages(q);
  return result.fold((f) => throw f.message, (l) => l);
});

// ── What Nijo remembers ──────────────────────────────────────────────────────

class MemoriesNotifier extends AsyncNotifier<NijoMemories> {
  @override
  Future<NijoMemories> build() async {
    final result = await ref.read(assistantRepositoryProvider).getMemories();
    return result.fold((f) => throw f.message, (m) => m);
  }

  /// Returns null on success, or an error message.
  Future<String?> _apply(FutureEither<NijoMemories> Function() call) async {
    final result = await call();
    if (!ref.mounted) return null;
    return result.fold((f) => f.message, (m) {
      state = AsyncData(m);
      return null;
    });
  }

  Future<String?> add(String text) =>
      _apply(() => ref.read(assistantRepositoryProvider).addMemory(text));
  Future<String?> remove(int id) =>
      _apply(() => ref.read(assistantRepositoryProvider).deleteMemory(id));
  Future<String?> forgetAll() =>
      _apply(() => ref.read(assistantRepositoryProvider).forgetAllMemories());
}

final memoriesProvider =
    AsyncNotifierProvider.autoDispose<MemoriesNotifier, NijoMemories>(
        MemoriesNotifier.new);

// ── Daily brief ──────────────────────────────────────────────────────────────

class BriefNotifier extends AsyncNotifier<BriefState> {
  @override
  Future<BriefState> build() async {
    final result = await ref.read(assistantRepositoryProvider).getBrief();
    return result.fold((f) => throw f.message, (b) => b);
  }

  /// Returns null on success, or an error message.
  Future<String?> change({bool? enabled, int? hour}) async {
    final result = await ref
        .read(assistantRepositoryProvider)
        .updateBrief(enabled: enabled, hour: hour);
    if (!ref.mounted) return null;
    return result.fold((f) => f.message, (b) {
      state = AsyncData(b);
      return null;
    });
  }
}

final briefProvider =
    AsyncNotifierProvider.autoDispose<BriefNotifier, BriefState>(BriefNotifier.new);

// ── Interview day ────────────────────────────────────────────────────────────

/// Today's (or the next) interview; null when none is coming up.
final interviewDayProvider =
    FutureProvider.autoDispose<InterviewDay?>((ref) async {
  final result = await ref.watch(assistantRepositoryProvider).getInterviewDay();
  return result.fold((f) => throw f.message, (d) => d);
});

// ── Nijo's journey ───────────────────────────────────────────────────────────

/// Nijo's eight milestones with the user (Home card + celebrations).
class JourneyNotifier extends AsyncNotifier<NijoJourney> {
  @override
  Future<NijoJourney> build() async {
    final result = await ref.read(assistantRepositoryProvider).getJourney();
    return result.fold((f) => throw f.message, (j) => j);
  }

  /// Everything new counts as celebrated once the first one is shown (web:
  /// no queue of toasts).
  Future<void> markSeen() async {
    final j = state.value;
    if (j == null || j.fresh.isEmpty) return;
    state = AsyncData(j.withoutFresh());
    await ref.read(assistantRepositoryProvider).markJourneySeen(j.fresh);
  }
}

final journeyProvider =
    AsyncNotifierProvider<JourneyNotifier, NijoJourney>(JourneyNotifier.new);

/// What waits for the user + the newest action. Refreshed each minute while
/// something watches it (Nijo's header), like the web.
final activitySummaryProvider = FutureProvider.autoDispose<
    ({ActivityCounts? counts, int latestId})?>((ref) async {
  final timer = Timer(const Duration(minutes: 1), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  final r = await ref.read(assistantRepositoryProvider).getActivitySummary();
  return r.fold((_) => null, (v) => v);
});

/// The newest id of something the user has seen (saved on the phone), so
/// it's announced once. 0 until known.
class SeenIdNotifier extends Notifier<int> {
  SeenIdNotifier(this._key);
  final String _key;

  @override
  int build() {
    SharedPreferences.getInstance().then((p) {
      final saved = p.getInt(_key) ?? 0;
      if (saved > state) state = saved;
    }).catchError((_) {});
    return 0;
  }

  /// The saved id, read from the phone (state may not have loaded yet).
  Future<int> saved() async {
    try {
      final p = await SharedPreferences.getInstance();
      final v = p.getInt(_key) ?? 0;
      if (v > state) state = v;
    } catch (_) {}
    return state;
  }

  Future<void> markSeen(int latestId) async {
    // Never write over a newer id saved before this state loaded.
    if (latestId <= await saved()) return;
    state = latestId;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setInt(_key, latestId);
    } catch (_) {}
  }
}

/// Newest activity seen, for the "new" dot (no dot before the first visit,
/// like the web).
final activitySeenProvider = NotifierProvider<SeenIdNotifier, int>(
    () => SeenIdNotifier('nj-activity-seen'));

/// Newest daily brief seen: today's brief opens by itself until then.
final briefSeenProvider = NotifierProvider<SeenIdNotifier, int>(
    () => SeenIdNotifier('nj-brief-seen'));
